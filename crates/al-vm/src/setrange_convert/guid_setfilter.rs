//! The measured cells of a Text, Code or Label given to a Guid field by `Record.SetFilter` or `FieldRef.SetFilter` (assumption
//! setrange-guid-text-setfilter; corpus PR 1985, tests/al-language/recordref-fieldref/fieldref/GuidSetFilterTextCells.al,
//! GuidSetFilterMixedCells.al and GuidSetFilterShapeCells.al). One table: a call is served when its filter text, the source of
//! each value (al-builtins `builtin_id::Src`, named by lowering), the run-time type of each value and the class of its text are
//! those of a cell, by equality. Every other call misses and keeps main's result. Record and FieldRef give the same result in
//! every cell (each `Rec_*` cell has its `Fr_*` twin), so the table has no receiver. The filter text `<>%1&<>%2` is the
//! entry set-filter-guid-not-and-texts (corpus PR 2257, GuidSetFilterAndCells.al), `and_pair`. Entry point: `cell`.

use super::{Filter, Value};
use al_builtins::assumptions::Assumption;
use al_builtins::builtin_id::Src;

/// What Business Central does with a measured call.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Outcome {
    /// It filters on the Guid each value holds (main's conversion).
    Guids,
    /// It raises the Guid format error (`InvalidGuidFormat`), without a filter error around it.
    InvalidGuid,
}

/// The source and run-time type of a value.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Kind {
    /// A Guid variable.
    GuidVar,
    /// A Text variable.
    Txt,
    /// A Code variable.
    Code,
    /// A text literal.
    Lit,
    /// A Label.
    Lbl,
}

/// How a text spells a Guid: blanks before and after, braces, lower-case letters.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct Spelling {
    lead: usize,
    trail: usize,
    braces: bool,
    lower: bool,
}

const fn spelled(lead: usize, trail: usize, braces: bool, lower: bool) -> Spelling {
    Spelling {
        lead,
        trail,
        braces,
        lower,
    }
}

/// `{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}`: braces, upper case, no blank.
const PLAIN: Spelling = spelled(0, 0, true, false);
/// One blank at either end, two at either end, one or two at the start only, one or two at the end only.
const B11: Spelling = spelled(1, 1, true, false);
const B22: Spelling = spelled(2, 2, true, false);
const B10: Spelling = spelled(1, 0, true, false);
const B01: Spelling = spelled(0, 1, true, false);
const B20: Spelling = spelled(2, 0, true, false);
const B02: Spelling = spelled(0, 2, true, false);
/// No braces; lower case; both.
const NB: Spelling = spelled(0, 0, false, false);
const LO: Spelling = spelled(0, 0, true, true);
const LN: Spelling = spelled(0, 0, false, true);

/// What a value holds.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Class {
    /// A Guid value, or a text of 8-4-4-4-12 hexadecimal characters in this spelling.
    Guid(Spelling),
    /// Exactly 32 hexadecimal characters.
    Hex32,
    /// One of `NO_GUID_TEXTS`.
    NoGuid,
    /// The text `XY`.
    Xy,
}

/// The texts that raise the Guid format error as the one value of `%1` and `<>%1`, from a Text variable, a Code variable and a
/// text literal: the empty text (GuidSetFilterTextCells.al Rec_Txt_Empty, Rec_Code_Empty, Rec_Lit_Empty) and the S5 cells of
/// GuidSetFilterShapeCells.al (Rec_S5_A, _Abc, _Abcd, _Abcde, _Abcdefgh, _Ghij, _Z, _Hex31, _Hex33, _G32, _D1, _D2, _D8, _D31).
/// `XY` is `Class::Xy`.
const NO_GUID_TEXTS: &[&str] = &[
    "",
    "A",
    "ABC",
    "ABCD",
    "ABCDE",
    "ABCDEFGH",
    "GHIJ",
    "Z",
    "ABCDEFABCDEFABCDEFABCDEFABCDEFA",
    "ABCDEFABCDEFABCDEFABCDEFABCDEFABC",
    "GBCDEFABCDEFABCDEFABCDEFABCDEFAB",
    "1",
    "12",
    "12345678",
    "1F2E3D4C5B6A49788695A4B3C2D1E0F",
];

/// The cell of the call with the filter text `filter`, the values `values` and their sources `sources`, and the entry that
/// serves it; `None` for a call no cell measures.
pub(super) fn cell(filter: Filter, sources: &[Src], values: &[Value]) -> Option<(Outcome, Assumption)> {
    let slot = |i: usize| -> Option<(Kind, Class)> {
        let kind = kind(*sources.get(i)?, values.get(i)?)?;
        Some((kind, class(values.get(i)?)?))
    };
    let corpus_1985 = Assumption::SetRangeGuidTextSetFilter;
    match (filter, sources.len(), values.len()) {
        (Filter::Pct1 | Filter::NotEqual, 1, 1) => Some((single(slot(0)?)?, corpus_1985)),
        (Filter::NotAnd, 2, 2) => Some((
            and_pair(slot(0)?, slot(1)?, values)?,
            Assumption::SetFilterGuidNotAndTexts,
        )),
        (Filter::Or, 2, 2) => {
            let outcome = pair(slot(0)?, slot(1)?)?;
            // Every pair cell that filters holds two different Guids (the null Guid, then another).
            let distinct = || match (guid_of(&values[0]), guid_of(&values[1])) {
                (Some(a), Some(b)) => a != b,
                _ => false,
            };
            (outcome == Outcome::InvalidGuid || distinct()).then_some((outcome, corpus_1985))
        }
        _ => None,
    }
}

/// One value in `%1` and `<>%1` (each cell observes both filter texts).
fn single((kind, class): (Kind, Class)) -> Option<Outcome> {
    use Kind::*;
    match (kind, class) {
        // GuidSetFilterTextCells.al Rec_Txt_Null, _Guid, _NoBraces, _Lower, _Padded and the Code_ and Lit_ ones;
        // GuidSetFilterMixedCells.al Rec_B22_Txt, Rec_B10_*, Rec_B01_*, Rec_B20_*, Rec_B02_* (Txt, Code, Lit).
        (Txt | Code | Lit, Class::Guid(PLAIN | NB | LO | B11 | B22 | B10 | B01 | B20 | B02)) => Some(Outcome::Guids),
        // GuidSetFilterMixedCells.al Rec_Hex32_*, Rec_Hex32Letters_*; GuidSetFilterShapeCells.al Rec_S6_LoHexDigits,
        // Rec_S6_LoHexLetters, Rec_S6_MixHex (upper, lower and mixed case, with and without digits; Txt, Code, Lit).
        (Txt | Code | Lit, Class::Hex32) => Some(Outcome::Guids),
        // Rec_Txt_Letters, Rec_Code_Letters, Rec_Lit_Letters (`XY`) and `NO_GUID_TEXTS`.
        (Txt | Code | Lit, Class::Xy | Class::NoGuid) => Some(Outcome::InvalidGuid),
        // GuidSetFilterShapeCells.al Rec_S4_LblGuid, _LblGuidB11, _LblGuidB22, _LblNullB11, _LblGuidB10, _LblGuidB01.
        (Lbl, Class::Guid(PLAIN | B11 | B22 | B10 | B01)) => Some(Outcome::Guids),
        // Rec_S4_LblXy.
        (Lbl, Class::Xy) => Some(Outcome::InvalidGuid),
        _ => None,
    }
}

/// Two values in `%1|%2`.
fn pair(a: (Kind, Class), b: (Kind, Class)) -> Option<Outcome> {
    use Kind::*;
    const P: Class = Class::Guid(PLAIN);
    const XY: Class = Class::Xy;
    let same_text_source = matches!((a.0, b.0), (Txt, Txt) | (Code, Code) | (Lit, Lit));
    match (a, b) {
        // GuidSetFilterMixedCells.al Rec_Mix_GuidVar_GuidVar .. Rec_Mix_TextLit_CodeVar (all sixteen pairs of the four sources;
        // two literals: GuidSetFilterTextCells.al Rec_Lit_TwoValuesOr).
        ((GuidVar | Txt | Code | Lit, P), (GuidVar | Txt | Code | Lit, P)) => Some(Outcome::Guids),
        // GuidSetFilterShapeCells.al P1: `XY` of each source next to a plain value of each source, either order
        // (Rec_P1_XyTxt_GuidVar .. Rec_P1_Lit_XyLit).
        ((Txt | Code | Lit, XY), (GuidVar | Txt | Code | Lit, P))
        | ((GuidVar | Txt | Code | Lit, P), (Txt | Code | Lit, XY)) => Some(Outcome::InvalidGuid),
        // P1: `XY` next to `XY`, every pair of sources but two literals (Rec_P1_XyTxt_XyTxt .. Rec_P1_XyLit_XyCode).
        ((Txt | Code, XY), (Txt | Code | Lit, XY)) | ((Lit, XY), (Txt | Code, XY)) => Some(Outcome::InvalidGuid),
        // P2, two blanks at either end: both values, the first only, the second only, of one source (Rec_P2_TxtB22_TxtB22,
        // Rec_P2_PlainTxt_TxtB22, Rec_P2_TxtB22_PlainTxt and the Code and Lit ones).
        ((_, Class::Guid(B22 | PLAIN)), (_, Class::Guid(B22 | PLAIN))) if same_text_source => Some(Outcome::Guids),
        // P2: a Guid variable next to it, either order (Rec_P2_GuidVar_TxtB22 .. Rec_P2_LitB22_GuidVar).
        ((GuidVar, P), (Txt | Code | Lit, Class::Guid(B22))) | ((Txt | Code | Lit, Class::Guid(B22)), (GuidVar, P)) => {
            Some(Outcome::Guids)
        }
        // P2, one blank at the start or at the end, Text variables only (Rec_P2_TxtB10_TxtB10, Rec_P2_PlainTxt_TxtB10,
        // Rec_P2_TxtB10_PlainTxt and the B01 ones).
        ((Txt, Class::Guid(B10)), (Txt, Class::Guid(B10 | PLAIN)))
        | ((Txt, P), (Txt, Class::Guid(B10)))
        | ((Txt, Class::Guid(B01)), (Txt, Class::Guid(B01 | PLAIN)))
        | ((Txt, P), (Txt, Class::Guid(B01))) => Some(Outcome::Guids),
        // P3, no braces, lower case, both: both values, the first only, the second only, of one source
        // (Rec_P3_TxtNb_TxtNb, Rec_P3_PlainTxt_TxtNb, Rec_P3_TxtNb_PlainTxt, the Lo and Ln ones, Code and Lit).
        ((_, Class::Guid(x @ (NB | LO | LN))), (_, Class::Guid(y))) if same_text_source && (y == x || y == PLAIN) => {
            Some(Outcome::Guids)
        }
        ((_, P), (_, Class::Guid(NB | LO | LN))) if same_text_source => Some(Outcome::Guids),
        // Rec_P3_TxtLn_TxtLn, Rec_P3_CodeLn_CodeLn, Rec_P3_LitLn_LitLn: the first value is the null Guid without braces, which has
        // no letter, so its spelling is `NB`.
        ((_, Class::Guid(NB)), (_, Class::Guid(LN))) if same_text_source => Some(Outcome::Guids),
        // P4: Rec_P4_LblB11_LblB11, Rec_P4_LblB22_LblB22, Rec_P4_GuidVar_LblB11, Rec_P4_LblB11_GuidVar, Rec_P4_Txt_LblB11.
        ((Lbl, Class::Guid(B11)), (Lbl, Class::Guid(B11)))
        | ((Lbl, Class::Guid(B22)), (Lbl, Class::Guid(B22)))
        | ((GuidVar, P), (Lbl, Class::Guid(B11)))
        | ((Lbl, Class::Guid(B11)), (GuidVar, P))
        | ((Txt, P), (Lbl, Class::Guid(B11))) => Some(Outcome::Guids),
        _ => None,
    }
}

/// Two texts in `<>%1&<>%2`, each a Text or Code variable or a literal (GuidSetFilterAndCells.al, corpus PR 2257). The cells
/// write the two texts in one spelling and one source kind: two literals, two Text variables, two Code variables, a literal then
/// a Text variable or a Text variable then a literal. A Code variable keeps no lower case. Two Guid variables are no sourced
/// call (lowering names no id for them: main's result).
fn and_pair(a: (Kind, Class), b: (Kind, Class), values: &[Value]) -> Option<Outcome> {
    use Kind::*;
    let sources = matches!(
        (a.0, b.0),
        (Txt, Txt) | (Code, Code) | (Lit, Lit) | (Lit, Txt) | (Txt, Lit)
    );
    let code = a.0 == Code;
    // A is in lower case without braces (`LN`) for a Text or a literal, in upper case (`NB`) for a Code variable
    // (the `Null`, `Xy` and `SameTwice` cells). The null Guid has no letter: `NB`.
    let a_text = if code { NB } else { LN };
    let (Some(ga), Some(gb)) = (guid_of(&values[0]), guid_of(&values[1])) else {
        // A text that is no Guid: `XY` beside A (XyFirst, XySecond).
        return match (a.1, b.1) {
            (Class::Xy, Class::Guid(s)) | (Class::Guid(s), Class::Xy) if sources && s == a_text => {
                Some(Outcome::InvalidGuid)
            }
            _ => None,
        };
    };
    let null = [0u8; 16];
    let (Class::Guid(sa), Class::Guid(sb)) = (a.1, b.1) else {
        return None;
    };
    let guids = match (ga == gb, ga == null || gb == null) {
        // BracesUpper, NoBracesUpper, NoBracesLower: A and B in one spelling.
        (false, false) => sa == sb && [PLAIN, NB, LN].contains(&sa) && !(code && sa == LN),
        // NullFirst, NullSecond: the null Guid (`NB`) and A.
        (false, true) => [(NB, a_text), (a_text, NB)].contains(&(sa, sb)),
        // SameTwice: A and A.
        (true, false) => sa == a_text && sb == a_text,
        // The null Guid twice: no cell.
        (true, true) => false,
    };
    (sources && guids).then_some(Outcome::Guids)
}

/// The kind of a value of source `src`; `None` for a run-time type the cells do not hold for that source.
fn kind(src: Src, v: &Value) -> Option<Kind> {
    match (src, v) {
        (Src::Variable, Value::Guid(_)) => Some(Kind::GuidVar),
        (Src::Variable, Value::Text(_)) => Some(Kind::Txt),
        (Src::Variable, Value::Code(_)) => Some(Kind::Code),
        (Src::Literal, Value::Text(_)) => Some(Kind::Lit),
        (Src::Label, Value::Text(_)) => Some(Kind::Lbl),
        _ => None,
    }
}

/// The class of a value; `None` for a text of no class.
fn class(v: &Value) -> Option<Class> {
    let s = match v {
        Value::Guid(_) => return Some(Class::Guid(PLAIN)),
        Value::Text(s) | Value::Code(s) => s.as_str(),
        _ => return None,
    };
    if s == "XY" {
        Some(Class::Xy)
    } else if NO_GUID_TEXTS.contains(&s) {
        Some(Class::NoGuid)
    } else if s.len() == 32 && s.bytes().all(|b| b.is_ascii_hexdigit()) {
        Some(Class::Hex32)
    } else {
        spelling(s).map(Class::Guid)
    }
}

/// How `s` spells a Guid: blanks (U+0020) at the ends, both braces or none, 8-4-4-4-12 hexadecimal characters whose letters are
/// all upper case or all lower case. `None` for every other text (letters of both cases among them: no cell).
fn spelling(s: &str) -> Option<Spelling> {
    let inner = s.trim_matches(' ');
    let lead = s.len() - s.trim_start_matches(' ').len();
    let trail = s.len() - lead - inner.len();
    let (body, braces) = match inner.strip_prefix('{').and_then(|b| b.strip_suffix('}')) {
        Some(body) => (body, true),
        None => (inner, false),
    };
    let b = body.as_bytes();
    let shaped = b.len() == 36
        && b.iter().enumerate().all(|(i, c)| match i {
            8 | 13 | 18 | 23 => *c == b'-',
            _ => c.is_ascii_hexdigit(),
        });
    let upper = b.iter().any(u8::is_ascii_uppercase);
    let lower = b.iter().any(u8::is_ascii_lowercase);
    (shaped && !(upper && lower)).then_some(spelled(lead, trail, braces, lower))
}

/// The Guid a value of class `Guid` holds.
fn guid_of(v: &Value) -> Option<[u8; 16]> {
    match v {
        Value::Guid(g) => Some(*g),
        Value::Text(s) | Value::Code(s) => al_builtins::ops::parse_guid(s.trim_matches(' ')),
        _ => None,
    }
}
