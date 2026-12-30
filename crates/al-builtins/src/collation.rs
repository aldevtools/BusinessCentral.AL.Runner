//! Text order for `<`, `>`, `<=` and `>=`: the culture order of the en-US service tier, not code
//! points (corpus:"Probe Format Eval Text"/Operators_TextComparison_IsCultureOrderAndCaseSensitiveEquality).
//!
//! Three levels, as in a UCA collation: letters compare by base letter first (`a` before `b`
//! whatever the case, punctuation before digits before letters, a space before a letter); an accent
//! comes next (`a` before `ä`); the case comes last (`a` before `A`). Equality is not decided here:
//! two texts are equal only when they are the same characters.
//!
//! Only ASCII and the accented Latin-1 letters have weights. `compare` refuses anything else; the total order of keys
//! (`compare_total`) puts it after every weighted letter, by code point, and a read whose answer rests on `Æ` or `æ`
//! there refuses unless it is the assumed shape (`ae_order_measured`). The order of two different accents on the same letter
//! is not pinned either.
//!
//! Text order for `<`, `>`, `<=` and `>=` (`compare`), and the key order of text values
//! (`compare_key`, `text_key_order`; `text_value_key_order` picks the Text key order, where `Æ` sorts
//! as `AE`, assumption `text-key-ae-sorts-as-ae`). `ae_order_measured` says which texts with `Æ`/`æ`
//! that order covers, `ae_decides_order` and `ae_equality_open` whether an order or an equality of
//! two texts rests on a letter outside it; `fold_accents` reads a text with its accents ignored.
//! Entry points: `compare`, `text_key_order`, `text_value_key_order`.

use std::cmp::Ordering;

/// ASCII punctuation and symbols in the order of the root collation, lowest first.
const SYMBOLS: &str = " _-,;:!?.'\"()[]{}@*/\\&#%`^+<=>|~$";

/// ASCII punctuation and symbols in the order of the keys of a normal record (SQL Server), lowest first; the hyphen and the
/// apostrophe are not here, as they do not count at the first level ([`compare_key`]). Measured: record/keys-sorting/
/// KeyPunctuationOrder.al:194-236 (staging r6980), the same for a Code and a Text key and at the start, inside and at the end of a
/// value. A double quote before a comma agrees with corpus:"LT Y14 SM Tests"/Evaluate_RecordId_TextKey.
const KEY_SYMBOLS: &str = " !\"#$%&()*,./:;?@[\\]^_`{|}~+<=>";

/// Accented Latin-1 letters and the base letter they fold to.
const ACCENTED: &[(&str, char)] = &[
    ("àáâãäå", 'a'),
    ("ç", 'c'),
    ("èéêë", 'e'),
    ("ìíîï", 'i'),
    ("ñ", 'n'),
    ("òóôõö", 'o'),
    ("ùúûü", 'u'),
    ("ýÿ", 'y'),
];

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
    /// The rows of a query: as the operators, with the letters `ø` and `ß` and the accents of [`accent_rank`].
    Query,
    /// Keys and filters: total, with the symbols of [`KEY_SYMBOLS`].
    Key,
}

/// The letter a character is weighed as and how often: `ß` is two `s` in the database's order
/// (corpus:"Filter Collation Nordic"/SortOrder_Database_TextAndCodeKey: `Straße` with `Strasse`).
fn spelled(c: char, rule: Rule) -> (char, usize) {
    if c == 'ß' && rule != Rule::Operator {
        ('s', 2)
    } else {
        (c, 1)
    }
}

/// The place of an accented letter among the accents of its base letter: by code point, but `á` before `à` (assumption
/// `latin-accent-order`).
fn accent_rank(c: char) -> char {
    match c {
        'á' => 'à',
        'à' => 'á',
        c => c,
    }
}

/// The order of two different accents on one letter; `None` when `rule` does not know it.
fn accent_order(p: char, q: char, rule: Rule) -> Option<Ordering> {
    let measured = |set: &str| set.contains(p) && set.contains(q);
    let query = measured("áàäå") || measured("öø");
    if rule == Rule::Operator || (rule == Rule::Query && !query) {
        return None;
    }
    if rule == Rule::Query || measured("áà") {
        crate::assumptions::assume(crate::assumptions::Assumption::LatinAccentOrder);
    }
    Some(accent_rank(p).cmp(&accent_rank(q)))
}

fn weight(c: char, rule: Rule) -> Result<Weight, String> {
    let total = rule == Rule::Key;
    let lower: char = c.to_lowercase().next().unwrap_or(c);
    let upper = c != lower;
    // `Ø` is an accented `O` to the database: corpus:"Filter Collation Nordic"/SortOrder_Database_TextAndCodeKey (`Øre`
    // between `Oeuvre` and `Oslo`).
    if lower == 'ø' && rule != Rule::Operator {
        return Ok(Weight {
            primary: 2000 + ('o' as u32 - 'a' as u32),
            accent: Some(lower),
            upper,
        });
    }
    if let Some((_, base)) = ACCENTED.iter().find(|(set, _)| set.contains(lower)) {
        return Ok(Weight {
            primary: 2000 + (*base as u32 - 'a' as u32),
            accent: Some(lower),
            upper,
        });
    }
    if lower.is_ascii_lowercase() {
        return Ok(Weight {
            primary: 2000 + (lower as u32 - 'a' as u32),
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

/// [`compare`] for the rows of a query, which the database orders: `ø` and `ß` have a weight too, and the accents of
/// [`accent_order`] an order.
pub fn compare_query(a: &str, b: &str) -> Result<Ordering, String> {
    compare_with(a, b, Rule::Query)
}

/// The order of a Code value and the Code bound of a range or a comparison filter: the key order, for ASCII and the letters
/// measured there: `Å`, `É`, `Ñ`, `Ö`, `Ø`, `ß` (corpus:"Filter Collation Nordic"/SetRange_Database_Ranges) and `Ä`, `Á`,
/// `À` (assumption `latin-accent-order`, marked where the order differs from the code points). `None` for a text with
/// another letter.
pub fn code_filter_order(a: &str, b: &str) -> Option<Ordering> {
    if a.is_ascii() && b.is_ascii() {
        return Some(text_key_order(a, b));
    }
    let known = |t: &str| t.chars().all(|c| c.is_ascii() || "ÅÉÑÖØßÄÁÀ".contains(c));
    if !known(a) || !known(b) {
        return None;
    }
    let order = text_key_order(a, b);
    let assumed = |t: &str| t.contains(['Ä', 'Á', 'À']);
    if (assumed(a) || assumed(b)) && order != a.cmp(b) {
        crate::assumptions::assume(crate::assumptions::Assumption::LatinAccentOrder);
    }
    Some(order)
}

/// [`compare`] as a total order, for sorting keys, with the symbols in the order of [`KEY_SYMBOLS`]: a character without a weight
/// follows the weighted ones (by code point), and two different accents on one letter are ordered by [`accent_rank`]. Never an `Err`.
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
        .then_with(|| a.cmp(b))
}

/// [`compare_key`] for a Text key whose values hold the capital `Æ`: it sorts as `AE`, and two texts that tie that way keep
/// the order of [`compare_key`] on the texts as written (assumption `text-key-ae-sorts-as-ae`, al-runner issue 8195: `Ærø`
/// between `a*b?` and `Alpha`). The small `æ` keeps its place after every weighted letter.
pub fn compare_text_key_expanded(a: &str, b: &str) -> Ordering {
    let expanded = |t: &str| t.replace('Æ', "AE");
    compare_key(&expanded(a), &expanded(b)).then_with(|| compare_key(a, b))
}

/// Whether a text holds the letter `Æ` or `æ`: outside the Text key order of assumption `text-key-ae-sorts-as-ae` their order is
/// not measured, and the code point order main gave is shown wrong for a Text field (al-runner issue 8195).
pub fn holds_ae(t: &str) -> bool {
    t.contains(['Æ', 'æ'])
}

/// Whether the order of `t` among other texts is measured where it holds `Æ` or `æ`: only the capital `Æ` in a Text value of
/// a normal record, compared with another Text value (assumption `text-key-ae-sorts-as-ae`, al-runner issue 8195, measured on
/// a normal table). The small `æ`, a Code value and a temporary record are not measured: the order main gives them is
/// shown wrong for a Text field by the same issue. A read of rows the store wrote refuses where its answer rests on such an
/// order ([`ae_decides_order`], al-data memory/held_cols.rs). Rows of a virtual table or of a restored database are not
/// noted by the store and not checked: they keep this order.
pub fn ae_order_measured(t: &str, text_value: bool, normal_record: bool) -> bool {
    !holds_ae(t) || (text_value && normal_record && t.chars().filter(|c| matches!(c, 'Æ' | 'æ')).all(|c| c == 'Æ'))
}

/// Whether the key order of the text values `a` and `b` ([`text_value_key_order`]) rests on a letter `Æ` or `æ` whose order
/// is not measured ([`ae_order_measured`]), so BC's order of the two may differ from it. The order is decided at the first place
/// where the first-level weights of the two texts differ (`compare_key`: trailing blanks, the hyphen and the apostrophe do not
/// count there; a Text key reads the capital `Æ` as `AE`). It rests on such a letter when, at that place or before it, a letter
/// `Æ` or `æ` of a text outside the measured shape stands against another letter of the other. Where both texts hold the same letters up to that place,
/// BC weighs them alike, whatever their weight: the answer is the one main gives.
pub fn ae_decides_order(a: &str, b: &str, both_text: bool, normal_record: bool) -> bool {
    if !holds_ae(a) && !holds_ae(b) {
        return false;
    }
    let measured = |t: &str| ae_order_measured(t, both_text, normal_record);
    if measured(a) && measured(b) {
        return false;
    }
    let expand = both_text && (a.contains('Æ') || b.contains('Æ'));
    // Each letter the first level compares, with the letter `Æ` or `æ` it comes from when the order of that letter in this text
    // is not measured (the capital `Æ` of a text in the measured shape is the assumed `AE`).
    let letters = |t: &str| {
        let open = !measured(t);
        let mut out: Vec<(char, Option<char>)> = Vec::with_capacity(t.len());
        for c in t.trim_end_matches(' ').chars().filter(|c| !matches!(c, '-' | '\'')) {
            match c {
                'Æ' if expand => out.extend([('A', open.then_some(c)), ('E', open.then_some(c))]),
                'Æ' | 'æ' => out.push((c, Some(c))),
                'ß' => out.extend([('s', None); 2]),
                _ => out.push((c, None)),
            }
        }
        out
    };
    let primary = |c: char| weight(c, Rule::Key).map_or(u32::MAX, |w| w.primary);
    for (x, y) in letters(a).iter().zip(&letters(b)) {
        if x.1 != y.1 {
            return true;
        }
        if primary(x.0) != primary(y.0) {
            return false;
        }
    }
    false
}

/// Whether two texts that main holds different could be equal to BC: they differ only where a letter `Æ` or `æ` stands against
/// `AE` or `ae`, or in the case of these letters. Their equality is not measured (al-runner issue 8195 measures an order).
/// Texts without these letters keep main's exact equality.
pub fn ae_equality_open(a: &str, b: &str) -> bool {
    let (a, b) = (a.trim_end_matches(' '), b.trim_end_matches(' '));
    if a == b || (!holds_ae(a) && !holds_ae(b)) {
        return false;
    }
    ae_fold(a) == ae_fold(b)
}

/// `t` as [`ae_equality_open`] compares it: without trailing blanks, `Æ` and `æ` written `ae`, in lower case.
pub fn ae_fold(t: &str) -> String {
    t.trim_end_matches(' ').replace(['Æ', 'æ'], "ae").to_lowercase()
}

/// Whether some text makes [`ae_equality_open`] true against `x`: `x` holds `Æ` or `æ`, or `ae` in any case. Every other value
/// keeps main's equality against every text.
pub fn ae_equality_reachable(x: &str) -> bool {
    holds_ae(x) || x.to_lowercase().contains("ae")
}

/// `t` with each accented letter of [`ACCENTED`] replaced by its base letter, in its case: the text as a filter that ignores
/// accents reads it (al-runner issue 8196, title: BC ignores accents under `@`).
pub fn fold_accents(t: &str) -> String {
    t.chars()
        .map(|c| {
            let lower = c.to_lowercase().next().unwrap_or(c);
            match ACCENTED.iter().find(|(set, _)| set.contains(lower)) {
                Some((_, base)) if c == lower => *base,
                Some((_, base)) => base.to_ascii_uppercase(),
                None => c,
            }
        })
        .collect()
}

/// The key order of two text values: [`text_field_key_order`] when both are Text values, [`text_key_order`] when either is a
/// Code value (the one place that decides it, for the store's key order and for a filter's ranges and comparisons).
pub fn text_value_key_order(a: &str, b: &str, both_text: bool) -> Ordering {
    if both_text {
        text_field_key_order(a, b)
    } else {
        text_key_order(a, b)
    }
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
    t.chars().flat_map(move |c| {
        let (c, times) = spelled(c, rule);
        std::iter::repeat_n(weight(c, rule).unwrap_or_default(), times)
    })
}

fn compare_general(a: &str, b: &str, rule: Rule) -> Result<Ordering, String> {
    if rule != Rule::Key {
        for c in a.chars().chain(b.chars()) {
            weight(spelled(c, rule).0, rule)?;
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
    // Only `ß` against `ss` is left. BC ties the two (corpus:"Filter Collation Nordic"/Equality_Database_Expansions `eqSharpS`);
    // two keys stay two here, `ß` first, as main keeps them.
    Ok(b.cmp(a))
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

/// The key order of two values of a Text field: [`text_key_order`], except that a capital `Æ` sorts as `AE`
/// ([`compare_text_key_expanded`], assumption `text-key-ae-sorts-as-ae`, al-runner issue 8195). A Code key
/// and a Text value against a Code value keep [`text_key_order`].
fn text_field_key_order(a: &str, b: &str) -> Ordering {
    if a.contains('Æ') || b.contains('Æ') {
        let (a, b) = (without_trailing_blanks(a), without_trailing_blanks(b));
        if a == b {
            return Ordering::Equal;
        }
        crate::assumptions::assume(crate::assumptions::Assumption::TextKeyAeSortsAsAe);
        return compare_text_key_expanded(a, b);
    }
    text_key_order(a, b)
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
                for rule in [super::Rule::Operator, super::Rule::Query, super::Rule::Key] {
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
        for (a, b) in [("Á1", "À1"), ("Ö1", "Ø1"), ("P", "ß"), ("ß", "SS"), ("Ø1", "P")] {
            assert_eq!(compare_query(a, b), Ok(Less), "{a} < {b}");
            assert_eq!(compare_query(b, a), Ok(Greater), "{b} > {a}");
            assert!(compare(a, b).is_err(), "{a} {b}");
        }
        assert!(compare_query("â", "ã").is_err());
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

    /// al-runner issue 8195 (assumption `text-key-ae-sorts-as-ae`): the measured key order of a Text field on BC 28.4 W1, `Ærø`
    /// as `AErø`. A Code key keeps main's order (`Æ` after every weighted letter), and so does the small `æ`.
    #[test]
    fn a_text_key_sorts_the_capital_ae_as_ae() {
        let want = ["", "a*b?", "Ærø", "Alpha", "alpha two", "Bravo", "Émile", "Zebra"];
        let mut got = want.to_vec();
        got.reverse();
        crate::assumptions::clear_hits();
        got.sort_by(|a, b| super::text_field_key_order(a, b));
        assert_eq!(got, want);
        assert!(crate::assumptions::take_hits().contains(&crate::assumptions::Assumption::TextKeyAeSortsAsAe));
        // Neighbors that keep main's order.
        assert_eq!(crate::ops::code_key_order("ÆRØ", "ZEBRA"), Greater);
        assert_eq!(super::text_field_key_order("ærø", "Zebra"), Greater);
        assert_eq!(
            super::text_field_key_order("ærø", "Zebra"),
            super::text_key_order("ærø", "Zebra")
        );
        // A tie once expanded keeps main's order, and trailing blanks still do not count.
        assert_eq!(super::text_field_key_order("AE", "Æ"), super::compare_key("AE", "Æ"));
        assert_eq!(super::text_field_key_order("Ærø ", "Ærø"), std::cmp::Ordering::Equal);
        // Texts without the letter take the same path as before, unmarked.
        crate::assumptions::clear_hits();
        assert_eq!(super::text_field_key_order("Alpha", "Bravo"), Less);
        assert!(crate::assumptions::take_hits().is_empty());
    }
}
