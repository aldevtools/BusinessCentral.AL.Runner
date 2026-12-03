//! The measured cells of Assumption::NoRowPartViewOrNonKeyLink (`no_row_part_served.rs`): one table, `CELLS`, of part
//! form x part kind x SubPageLink form x view form x host triggers, each row the cells one source measured (corpus PR 1850,
//! pages/parts/NoRowPart*.al, merged into corpus master, not pinned; the reporter's repro of al-runner issue 10025). A part
//! whose facts are no row of the table keeps main's path. The link and view forms are structural patterns over the part's
//! table and the host's table (`Term`, `View`), named as the probe names its hosts (`PG NRP H LT L<n> V<m>`).
//! Entry point: `measured_cell`.

use al_builtins::value::RtType;
use al_data::TableDef;
use al_ir as ir;

/// The forms of part the evidence holds.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum PartForm {
    /// Corpus PR 1850: the four logging triggers (`no_row_part_served::PROBE_TRIGGERS`).
    Probe,
    /// al-runner issue 10025, the reporter's repro: no trigger.
    Reporter,
}

/// The part kinds of the cells: the part page's SourceTableTemporary, InsertAllowed and DeleteAllowed as written. A
/// property not written is its own form, never read as its default: no probe page leaves out a property another kind
/// writes.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PartKind {
    /// Temporary, InsertAllowed false, DeleteAllowed false (NoRowPartListTemp.al:62-70; the reporter's pages 51022 and
    /// 51025).
    Lt,
    /// Temporary, InsertAllowed true, DeleteAllowed not written (NoRowPartInsertAllowed.al:58-63).
    Li,
    /// SourceTableTemporary not written, InsertAllowed false, DeleteAllowed false (NoRowPartListTable.al:60-67).
    Lr,
}

/// SourceTableTemporary, InsertAllowed and DeleteAllowed of each kind as its probe pages write them (`None`: not written).
const KINDS: [(PartKind, [Option<bool>; 3]); 3] = [
    (PartKind::Lt, [Some(true), Some(false), Some(false)]),
    (PartKind::Li, [Some(true), Some(true), None]),
    (PartKind::Lr, [None, Some(false), Some(false)]),
];

/// One SubPageLink term of the cells. The part table is the probe's (`key_shape`): a Code and an Integer key field; the
/// host's key is one Code field.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Term {
    /// `<first key field> = field(<the host's key field>)`, both Code (`"Item No." = field("No.")`).
    KeyField,
    /// `<first key field> = const(<one value>)` (`"Item No." = const('H1')`).
    KeyConst,
    /// `<first key field> = filter(<one value>)` (`"Item No." = filter('H1')`).
    KeyFilterOne,
    /// `<first key field> = filter(<value>|<value>)` (`"Item No." = filter('H1|H2')`).
    KeyFilterTwo,
    /// `<second key field> = field(<an Integer host field off its key>)` (`Line = field(Num)`).
    SecondKeyField,
    /// `<a Boolean field off the key> = const(true)` (`"Show Line" = const(true)`).
    BoolConstTrue,
    /// `<a Boolean field off the key> = filter(true)` (`"Show Line" = filter(true)`).
    BoolFilterTrue,
    /// `<a Code field off the key> = field(<a Code host field off its key>)` (`Cat = field(Alt)`).
    CodeField,
    /// `<a Code field off the key> = const(<one value>)` (`Cat = const('X')`).
    CodeConst,
}

type Link = &'static [Term];
use Term::*;
// The twelve link forms, in source order, from the hosts `PG NRP H LT L<n> V0` (NoRowPartListTemp.al:126 for L1, then every
// 42 lines to :588 for L12).
const L1: Link = &[KeyField];
const L2: Link = &[KeyField, BoolConstTrue];
const L3: Link = &[KeyConst];
const L4: Link = &[KeyField, CodeField];
const L5: Link = &[KeyFilterOne];
const L6: Link = &[KeyFilterTwo];
const L7: Link = &[BoolConstTrue];
const L8: Link = &[KeyField, SecondKeyField];
const L9: Link = &[KeyField, CodeConst];
const L10: Link = &[KeyField, BoolFilterTrue];
const L11: Link = &[CodeConst];
const L12: Link = &[CodeField];

/// The view forms of the cells: a SourceTableView of the part or a SubPageView of its control, each of one WHERE term.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum View {
    /// V0: neither.
    None,
    /// V1: SourceTableView `where(<a Boolean field off the key> = const(true))` (NoRowPartListTemp.al:630).
    OwnBoolTrue,
    /// V2: SubPageView `where(<a Boolean field off the key> = const(true))` (NoRowPartListTemp.al:1199).
    SubBoolTrue,
    /// V3: SourceTableView `where(<a Code field off the key> = const(<one value>))` (NoRowPartListTemp.al:1715).
    OwnCodeConst,
    /// V4: SourceTableView `where(<first key field> = filter(<value>|<value>))` (NoRowPartListTemp.al:2284).
    OwnKeyFilterTwo,
    /// V5: SourceTableView `where(<first key field> = const(<one value>))` (NoRowPartListTemp.al:2853).
    OwnKeyConst,
    /// V6: SourceTableView `where(<an Integer field off the key> = const(<a number>))` (NoRowPartListTemp.al:3422).
    OwnIntConst,
}

/// A row of `CELLS`: form, kind, links, views, whether the host declares a trigger.
type Row = (PartForm, PartKind, &'static [Link], &'static [View], bool);

const ALL_VIEWS: &[View] = &[
    View::None,
    View::OwnBoolTrue,
    View::SubBoolTrue,
    View::OwnCodeConst,
    View::OwnKeyFilterTwo,
    View::OwnKeyConst,
    View::OwnIntConst,
];

/// The cells, per row: form, kind, the link forms and the view forms measured in every combination, and whether the host
/// declares a trigger (no probe host and not the reporter's host does; they have action triggers only:
/// NoRowPartListTemp.al:126-168, ReproLinkCard.Page.al).
const CELLS: [Row; 4] = [
    // NoRowPartListTemp.al: 12 x 7 hosts, :126 to :3949.
    (
        PartForm::Probe,
        PartKind::Lt,
        &[L1, L2, L3, L4, L5, L6, L7, L8, L9, L10, L11, L12],
        ALL_VIEWS,
        false,
    ),
    // NoRowPartInsertAllowed.al: L1 to L4 x V0, V1, V3, hosts :121 to :711.
    (
        PartForm::Probe,
        PartKind::Li,
        &[L1, L2, L3, L4],
        &[View::None, View::OwnBoolTrue, View::OwnCodeConst],
        false,
    ),
    // NoRowPartListTable.al: L1 to L4, L7, L11 x V0, V1, V3, hosts :123 to :965.
    (
        PartForm::Probe,
        PartKind::Lr,
        &[L1, L2, L3, L4, L7, L11],
        &[View::None, View::OwnBoolTrue, View::OwnCodeConst],
        false,
    ),
    // The reporter's four parts (ReproLinkCard.Page.al): pages 51022 (V1) and 51025 (V0), each under L1 and L2.
    (
        PartForm::Reporter,
        PartKind::Lt,
        &[L1, L2],
        &[View::None, View::OwnBoolTrue],
        false,
    ),
];

/// Whether the part is in a row of `CELLS`: its form, its SourceTableTemporary, InsertAllowed and DeleteAllowed as written
/// (`props`), its link from `host` (with the control's SubPageView), its SourceTableView as written (`own_view`), and
/// whether the host declares a trigger.
pub(super) fn measured_cell(
    form: PartForm,
    props: [Option<String>; 3],
    link: &ir::PartLink,
    own_view: Option<&str>,
    (part, host): (&TableDef, &TableDef),
    host_triggers: bool,
) -> bool {
    let (Some(kind), Some(link_form), Some(view)) = (
        part_kind(props),
        link_form(link, part, host),
        view_form(own_view, link.view.as_deref(), part),
    ) else {
        return false;
    };
    CELLS.iter().any(|(f, k, links, views, t)| {
        *f == form && *k == kind && links.contains(&link_form) && views.contains(&view) && *t == host_triggers
    })
}

/// The part kind of the three properties as written (`None`: not written), `None` outside `KINDS` or for a value other
/// than true or false.
fn part_kind(props: [Option<String>; 3]) -> Option<PartKind> {
    let mut values = [None; 3];
    for (value, written) in values.iter_mut().zip(props) {
        match written.map(|w| w.to_ascii_lowercase()).as_deref() {
            None => {}
            Some("true") => *value = Some(true),
            Some("false") => *value = Some(false),
            Some(_) => return None,
        }
    }
    KINDS.iter().find(|(_, want)| *want == values).map(|(kind, _)| *kind)
}

/// The link form of `link` from `host` to `part`, `None` when it is none of L1 to L12.
fn link_form(link: &ir::PartLink, part: &TableDef, host: &TableDef) -> Option<Link> {
    let host_key = match host.keys.first().map(|k| k.as_slice()) {
        Some(&[k]) if is(host, k, Ty::Code) => k,
        _ => return None,
    };
    if !key_shape(part) || link.provider.is_some() || !link.enum_values.is_empty() || !link.not_blank.is_empty() {
        return None;
    }
    let mut terms = Vec::new();
    for (i, e) in link.entries.iter().enumerate() {
        let term = match e {
            ir::LinkEntry::Field(pf, hf) => {
                let on_key = host_key == *hf;
                match (role(part, *pf)?, on_key, host.fields.get(*hf).map(|f| &f.ty)) {
                    (Role::FirstKey, true, Some(RtType::Code(_))) => KeyField,
                    (Role::SecondKey, false, Some(RtType::Integer)) => SecondKeyField,
                    (Role::Off(Ty::Code), false, Some(RtType::Code(_))) => CodeField,
                    _ => return None,
                }
            }
            ir::LinkEntry::Filter(pf, text) => term_of(role(part, *pf)?, link.consts.contains(&i), text)?,
            ir::LinkEntry::FieldFilter(..) => return None,
        };
        terms.push(term);
    }
    [L1, L2, L3, L4, L5, L6, L7, L8, L9, L10, L11, L12]
        .into_iter()
        .find(|l| *l == terms.as_slice())
}

/// The view form of the part's SourceTableView `own` and its control's SubPageView `sub` (each as written), `None` outside.
fn view_form(own: Option<&str>, sub: Option<&str>, part: &TableDef) -> Option<View> {
    if !key_shape(part) {
        return None;
    }
    match (own, sub) {
        (None, None) => Some(View::None),
        (Some(_), Some(_)) => None,
        (None, Some(sub)) => match where_term(sub, part)? {
            (Role::Off(Ty::Boolean), true, v) if v == "true" => Some(View::SubBoolTrue),
            _ => None,
        },
        (Some(own), None) => match where_term(own, part)? {
            (Role::Off(Ty::Boolean), true, v) if v == "true" => Some(View::OwnBoolTrue),
            (Role::Off(Ty::Code), true, v) if one_value(&v) => Some(View::OwnCodeConst),
            (Role::FirstKey, false, v) if two_values(&v) => Some(View::OwnKeyFilterTwo),
            (Role::FirstKey, true, v) if one_value(&v) => Some(View::OwnKeyConst),
            (Role::Off(Ty::Integer), true, v) if !v.is_empty() && v.chars().all(|c| c.is_ascii_digit()) => {
                Some(View::OwnIntConst)
            }
            _ => None,
        },
    }
}

/// The types of the fields the cells filter.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Ty {
    Code,
    Integer,
    Boolean,
}

/// The place of a stored field of the part table.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Role {
    FirstKey,
    SecondKey,
    Off(Ty),
}

/// The probe's part table (NoRowPartTables.al:23-39, the reporter's ReproLinkRow.Table.al): a primary key of a stored
/// Code field and a stored Integer field.
fn key_shape(t: &TableDef) -> bool {
    matches!(t.keys.first().map(|k| k.as_slice()), Some(&[a, b]) if is(t, a, Ty::Code) && is(t, b, Ty::Integer))
}

fn is(t: &TableDef, pos: usize, ty: Ty) -> bool {
    t.fields.get(pos).is_some_and(|f| f.stored && ty_of(&f.ty) == Some(ty))
}

fn ty_of(ty: &RtType) -> Option<Ty> {
    match ty {
        RtType::Code(_) => Some(Ty::Code),
        RtType::Integer => Some(Ty::Integer),
        RtType::Boolean => Some(Ty::Boolean),
        _ => None,
    }
}

/// The role of field `pos` of `part` (`key_shape` holds), `None` for a field that is not stored or of another type.
fn role(part: &TableDef, pos: usize) -> Option<Role> {
    let f = part.fields.get(pos).filter(|f| f.stored)?;
    let ty = ty_of(&f.ty)?;
    Some(match part.keys[0].iter().position(|&k| k == pos) {
        Some(0) => Role::FirstKey,
        Some(_) => Role::SecondKey,
        None => Role::Off(ty),
    })
}

/// The term of a `const(text)` (`is_const`) or `filter(text)` link entry on a field of `role`.
fn term_of(role: Role, is_const: bool, text: &str) -> Option<Term> {
    let t = text.trim();
    Some(match (role, is_const) {
        (Role::FirstKey, true) if one_value(t) => KeyConst,
        (Role::FirstKey, false) if one_value(t) => KeyFilterOne,
        (Role::FirstKey, false) if two_values(t) => KeyFilterTwo,
        (Role::Off(Ty::Boolean), true) if t.eq_ignore_ascii_case("true") => BoolConstTrue,
        (Role::Off(Ty::Boolean), false) if t.eq_ignore_ascii_case("true") => BoolFilterTrue,
        (Role::Off(Ty::Code), true) if one_value(t) => CodeConst,
        _ => return None,
    })
}

/// `text`, without one pair of enclosing single quotes, is one value of letters and digits.
fn one_value(text: &str) -> bool {
    let v = unquoted(text);
    !v.is_empty() && v.chars().all(|c| c.is_ascii_alphanumeric())
}

/// `text`, without one pair of enclosing single quotes, is two values of letters and digits joined by `|`.
fn two_values(text: &str) -> bool {
    let v = unquoted(text);
    let parts: Vec<&str> = v.split('|').collect();
    parts.len() == 2 && parts.iter().all(|p| one_value(p))
}

fn unquoted(text: &str) -> &str {
    let t = text.trim();
    t.strip_prefix('\'').and_then(|s| s.strip_suffix('\'')).unwrap_or(t)
}

/// The one term of a view written `where(<field> = const(<value>))` or `where(<field> = filter(<value>))`: the field's
/// role, whether it is a const, and the value (lower case, without white space and double quotes).
fn where_term(raw: &str, part: &TableDef) -> Option<(Role, bool, String)> {
    let s = squeezed(raw);
    let inner = s.strip_prefix("where(")?.strip_suffix(')')?;
    let (name, rhs) = inner.split_once('=')?;
    let (is_const, value) = if let Some(v) = rhs.strip_prefix("const(") {
        (true, v.strip_suffix(')')?)
    } else {
        (false, rhs.strip_prefix("filter(")?.strip_suffix(')')?)
    };
    if value.contains(['(', ')', '=', ',']) {
        return None;
    }
    let pos = part.fields.iter().position(|f| squeezed(&f.name) == name)?;
    Some((role(part, pos)?, is_const, value.to_string()))
}

/// `s` lower case, without white space and double quotes.
fn squeezed(s: &str) -> String {
    s.chars()
        .filter(|c| !c.is_whitespace() && *c != '"')
        .flat_map(char::to_lowercase)
        .collect()
}
