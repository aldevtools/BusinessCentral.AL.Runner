//! Report column sources: the one parser of al-sema lowering for a column's source ([`ColumnSource`]: `Field`, `Item.Field`,
//! `Global.Field`, `Parent.Field`; reports.rs:1137 and alcodes.rs:2069, :2128 still read it themselves, issue 9449), and the gates of the column shapes a probe measures beyond the general column rules of `reports.rs`. Each
//! gate is one allowlist predicate over the facts of its cells; it sets a field of `ir::ReportColumn` that al-vm reads:
//! - a qualifier that holds a dot (`"Dq. Row".Qty`): [`dotted_columns_on`], [`dotted_column_measured`],
//!   [`dotted_qualifier_measured`] (assumption `report-column-dotted-item-qualifier`);
//! - [`measured_field`] of a column over a field of its own item, and [`parent_fields`] for a field of the direct parent
//!   (`ir::MeasuredField`).
//!
//! [`unknown_field_members`] is no such gate: it gives the columns that do not compile (AL0132), for `alcodes.rs`.
//!
//! Every gate cites corpus PR 1652 (tests/al-language/reports/dataset/DataItemNamesDottedQualifier.al at cf6884b9, merged,
//! not yet pinned) or the pinned corpus.

use super::*;
use crate::members::FieldInfo;

/// A column's source split at each dot outside double quotes (`"Dq. Row".Name.ToUpper()` is `Dq. Row`, `Name`, `ToUpper()`),
/// each part trimmed and unquoted as the lexer unquotes a name (`ast::unquote_ident`). The one reader of al-sema lowering:
/// `Owner::columns`, `caption_sources` and the gates of this module (issue 9449 moves the others here).
pub(super) struct ColumnSource {
    pub parts: Vec<String>,
    /// The parts as written: quotes, letter case and blanks kept.
    pub written: Vec<String>,
    /// Every part is a name: an identifier or a quoted identifier (the tokens `ast::Section::arg_name_parts` reads).
    names: bool,
}

impl ColumnSource {
    pub fn of(column: &ast::Section) -> ColumnSource {
        let raw = column.args_raw().get(1).cloned().unwrap_or_default();
        let raw_parts = crate::scan::split_names(raw.trim(), '.');
        ColumnSource {
            names: raw_parts.iter().all(|p| is_name(p.trim())),
            parts: raw_parts.iter().map(|p| ast::unquote_ident(p.trim())).collect(),
            written: raw_parts.iter().map(|p| p.to_string()).collect(),
        }
    }

    /// `Qualifier.Member`: exactly two parts, each a name.
    pub fn qualified(&self) -> Option<(&str, &str)> {
        match self.parts.as_slice() {
            [q, m] if self.names => Some((q, m)),
            _ => None,
        }
    }

    /// The source has a qualifier that holds a dot.
    pub fn dotted(&self) -> bool {
        self.parts.len() > 1 && self.parts[0].contains('.')
    }
}

/// An identifier (a letter or `_`, then letters, digits or `_`: al-syntax `lexer.rs`) or a quoted identifier.
fn is_name(p: &str) -> bool {
    if p.len() >= 2 && p.starts_with('"') && p.ends_with('"') {
        return true;
    }
    let mut chars = p.chars();
    chars.next().is_some_and(|c| c == '_' || c.is_alphabetic()) && chars.all(|c| c == '_' || c.is_alphanumeric())
}

/// A name that holds no dot.
fn undotted(name: &str) -> bool {
    name.chars().all(|c| c != '.')
}

/// How a column's source names a field of its own data item, with the field's name as declared.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Written {
    /// `Field`.
    Bare,
    /// `Item.Field` with the item's name as declared (the name may hold a dot: the dotted report's columns are on).
    Qualified,
}

/// The rule of column `column` of the report itself over field `f` of its own data item's table `t`, written `written`.
pub(super) fn measured_field(f: &FieldInfo, t: usize, column: &ast::Section, written: Written) -> ir::MeasuredField {
    use ir::MeasuredField as M;
    match written {
        Written::Bare if amount_places_pinned(f, t, column) => M::AmountOverPlaces,
        Written::Qualified if field_unit_amount_measured(f, t, column) => M::UnitAmount,
        Written::Qualified if amount_places_measured(f, t, column) => M::AmountOverPlaces,
        Written::Qualified if option_caption_measured(f, t, column) => M::OptionCaption,
        _ => M::None,
    }
}

/// Whether `source` is `"A. B".Field` with the dotted name of its own data item, whose first argument is `item`.
pub(super) fn names_dotted_item(source: &ColumnSource, item: Option<&String>) -> bool {
    let Some((qualifier, _)) = source.qualified() else {
        return false;
    };
    qualifier.contains('.') && item.is_some_and(|i| crate::scan::unquote_double(i).eq_ignore_ascii_case(qualifier))
}

/// The shape of the properties column `column` states: none, exactly `IncludeCaption = true`, exactly `DecimalPlaces = 4 : 4`
/// (the one value probe :82 measures), or anything else (`None`).
#[derive(Clone, Copy, PartialEq)]
enum ColumnShape {
    NoProperty,
    IncludeCaption,
    DecimalPlaces,
}

fn column_shape(column: &ast::Section) -> Option<ColumnShape> {
    let stated: Vec<(String, String)> = column
        .properties()
        .map(|p| {
            (
                p.name().to_ascii_lowercase(),
                p.value_text().trim().to_ascii_lowercase(),
            )
        })
        .collect();
    match stated.as_slice() {
        [] => Some(ColumnShape::NoProperty),
        [(name, value)] if name == "includecaption" && value == "true" => Some(ColumnShape::IncludeCaption),
        [(name, value)] if name == "decimalplaces" && value.split_whitespace().collect::<String>() == "4:4" => {
            Some(ColumnShape::DecimalPlaces)
        }
        _ => None,
    }
}

/// Property `name` of field `f` as written, trimmed; DecimalPlaces without blanks (`0 : 5` is `0:5`).
fn field_prop(f: &FieldInfo, name: &str) -> Option<String> {
    let v = f
        .properties
        .iter()
        .find(|(n, _)| n.eq_ignore_ascii_case(name))?
        .1
        .trim();
    Some(if name.eq_ignore_ascii_case("DecimalPlaces") {
        v.split_whitespace().collect()
    } else {
        v.to_string()
    })
}

/// A normal field table `t` declares itself, whose caption no tableextension changes and that states no CaptionML: the
/// field facts every cell of DataItemNamesDottedQualifier.al shares (:30-37, :348-359 at cf6884b9), and of the field of
/// corpus:table:"LT RCF Row".
fn plain_own_field(f: &FieldInfo, t: usize) -> bool {
    f.class == crate::members::FieldClass::Normal
        && f.declared_in == Some(t)
        && !f.caption_modified
        && field_prop(f, "CaptionML").is_none()
}

/// The AutoFormatType, AutoFormatExpression and DecimalPlaces field `f` states ([`field_prop`]).
fn field_formats(f: &FieldInfo) -> (Option<String>, Option<String>, Option<String>) {
    let p = |name: &str| field_prop(f, name);
    (p("AutoFormatType"), p("AutoFormatExpression"), p("DecimalPlaces"))
}

/// A Decimal field with AutoFormatType 1, no AutoFormatExpression and DecimalPlaces 0:3, a Caption as `captioned` says.
fn amount_places_field(f: &FieldInfo, t: usize, captioned: bool) -> bool {
    let formats = field_formats(f);
    plain_own_field(f, t)
        && f.ty == crate::types::Ty::Decimal
        && field_prop(f, "Caption").is_some() == captioned
        && (formats.0.as_deref(), formats.1.as_deref(), formats.2.as_deref()) == (Some("1"), None, Some("0:3"))
}

/// The pinned bare column over an AutoFormatType 1 field with DecimalPlaces 0:3 (reports/dataset/
/// corpus:"LT RCF Tests": field corpus:table:"LT RCF Row" without Caption, column corpus:report:"LT RCF Rpt" without property; `#,##0.00` from BC 28 at corpus:"LT RCF Tests"/RCF_AutoFormatColumns_AndOptionCaptions,
/// `#,##0.###` on BC 27 at corpus:"LT RCF Tests"/RCF_AutoFormatColumns_AndOptionCaptions).
fn amount_places_pinned(f: &FieldInfo, t: usize, column: &ast::Section) -> bool {
    amount_places_field(f, t, false) && column_shape(column) == Some(ColumnShape::NoProperty)
}

/// Assumption `report-column-field-amount-places-format` (corpus PR 1652 at cf6884b9): `Item.Field` over the field :35
/// (AutoFormatType 1, DecimalPlaces 0:3, a Caption) under exactly IncludeCaption = true (:115), lines :286 and :288.
fn amount_places_measured(f: &FieldInfo, t: usize, column: &ast::Section) -> bool {
    amount_places_field(f, t, true) && column_shape(column) == Some(ColumnShape::IncludeCaption)
}

/// Assumption `report-column-qualified-option-caption` (corpus PR 1652 at cf6884b9): `Item.Field` over the Option field :356
/// (a Caption, `OptionMembers = " ",Open,Closed`, `OptionCaption = ' ,DQ Open cap,DQ Closed cap'`) under exactly
/// IncludeCaption = true (:428), line :678: a caption that is not empty for each member, no CaptionML or format property, and
/// no tableextension that sets OptionCaption or OptionCaptionML (the cell has none).
fn option_caption_measured(f: &FieldInfo, t: usize, column: &ast::Section) -> bool {
    let (crate::types::Ty::Option(members), Some(captions)) = (&f.ty, field_prop(f, "OptionCaption")) else {
        return false;
    };
    let captions = captions
        .strip_prefix('\'')
        .and_then(|c| c.strip_suffix('\''))
        .unwrap_or_default();
    let captions: Vec<&str> = captions.split(',').collect();
    plain_own_field(f, t)
        && field_prop(f, "Caption").is_some()
        && field_prop(f, "OptionCaptionML").is_none()
        && f.option_caption_modified_by.is_empty()
        && field_formats(f) == (None, None, None)
        && members.len() == captions.len()
        && captions.iter().all(|c| c.chars().count() > 0)
        && column_shape(column) == Some(ColumnShape::IncludeCaption)
}

/// Whether column `column` over field `f` of its own data item's table `t`, written `Item.Field` with the item's and the field's
/// names as declared, takes the `decimalformatter` of the field's AutoFormatType 2 (`#,##0.00###`, as a column's own
/// AutoFormatType 2 does: al-vm `column_formatter.rs`): assumption `report-column-field-unit-amount-format`, corpus PR 1652
/// (DataItemNamesDottedQualifier.al at cf6884b9): [`plain_own_field`] with a Caption, Decimal, AutoFormatType 2, no
/// AutoFormatExpression (:34, columns :78 and :114, lines :236 and :286) or AutoFormatExpression '' (:354, columns :389 and
/// :426, lines :630 and :692), no DecimalPlaces; a column of the report itself that states exactly IncludeCaption = true.
/// Every other column over such a field keeps the formatter of DecimalPlaces.
fn field_unit_amount_measured(f: &FieldInfo, t: usize, column: &ast::Section) -> bool {
    let formats = field_formats(f);
    plain_own_field(f, t)
        && f.ty == crate::types::Ty::Decimal
        && field_prop(f, "Caption").is_some()
        && matches!(
            (formats.0.as_deref(), formats.1.as_deref(), formats.2.as_deref()),
            (Some("2"), None | Some("''"), None)
        )
        && column_shape(column) == Some(ColumnShape::IncludeCaption)
}

/// Whether column `column` over field `f` of table `t`, written with its data item's dotted name (`"Dq. Row".Qty`, the name
/// in the item's own case), is a shape corpus PR 1652 measures (assumption `report-column-dotted-item-qualifier`;
/// tests/al-language/reports/dataset/DataItemNamesDottedQualifier.al at cf6884b9; labels :224, :565-567, values :236,
/// :596-633). [`plain_own_field`], and by type:
/// - Text with a Caption (:31, :351), Date or Enum with a Caption (:352, :348), Code or Integer with or without one (:349,
///   :357, :350, :358), no DecimalPlaces, AutoFormatType or AutoFormatExpression, a column that states
///   exactly IncludeCaption = true (:75, :383-393); the Date and the Enum field also under a column without property
///   (:395, :398, values :600, :614);
/// - Decimal, with or without a Caption, by (AutoFormatType, AutoFormatExpression, DecimalPlaces): (none, none, any) under
///   IncludeCaption or a column DecimalPlaces = 4 : 4 (:32, :36, :37, :76, :80-82); (1, none, none) (:33, :77) and (0, none, none)
///   (:359, :394) under IncludeCaption; (0, none, 0:5) and (1, '', none) under IncludeCaption or no property (:353, :355,
///   :388, :390, :396, :397); AutoFormatType 2 only where [`field_unit_amount_measured`] holds.
///
/// Every other dotted shape keeps main's answer (no field); an Option field too (:616 is served undotted only, by
/// [`option_caption_measured`]). [`dotted_column_measured`] reads it for each own-item column of the report.
fn dotted_qualifier_measured(f: &FieldInfo, t: usize, column: &ast::Section) -> bool {
    use crate::types::Ty;
    use ColumnShape::*;
    let Some(shape) = column_shape(column) else {
        return false;
    };
    let p = |name: &str| field_prop(f, name);
    let captioned = p("Caption").is_some();
    let formats = field_formats(f);
    let no_format = formats == (None, None, None);
    let typed = match &f.ty {
        Ty::Text(_) => return dotted_text_measured(f, t, column, IncludeCaption),
        Ty::Date | Ty::Enum(_) => captioned && no_format && matches!(shape, IncludeCaption | NoProperty),
        Ty::Code(_) | Ty::Integer => no_format && shape == IncludeCaption,
        Ty::Option(_) => option_caption_measured(f, t, column),
        Ty::Decimal => match (formats.0.as_deref(), formats.1.as_deref(), formats.2.as_deref()) {
            (None, None, _) => matches!(shape, IncludeCaption | DecimalPlaces),
            // Only where the field formatter answers AutoFormatType 2 as BC does.
            (Some("2"), _, _) => field_unit_amount_measured(f, t, column),
            (Some("1" | "0"), None, None) => shape == IncludeCaption,
            (Some("1"), None, Some("0:3")) => amount_places_measured(f, t, column),
            (Some("0"), None, Some("0:5")) | (Some("1"), Some("''"), None) => {
                matches!(shape, IncludeCaption | NoProperty)
            }
            _ => false,
        },
        _ => false,
    };
    plain_own_field(f, t) && typed
}

/// Whether field `f` of table `t` is a Text field with a Caption that [`dotted_qualifier_measured`] admits (:31, :351: no
/// DecimalPlaces, AutoFormatType or AutoFormatExpression) and `column` states exactly the properties of `shape`.
fn dotted_text_measured(f: &FieldInfo, t: usize, column: &ast::Section, shape: ColumnShape) -> bool {
    plain_own_field(f, t)
        && matches!(f.ty, crate::types::Ty::Text(_))
        && field_prop(f, "Caption").is_some()
        && field_formats(f) == (None, None, None)
        && column_shape(column) == Some(shape)
}

/// A column whose source is a member its field's type does not have: AL0132.
pub(crate) struct UnknownMember {
    pub column: ast::Section,
    pub type_name: &'static str,
    pub member: String,
}

/// The columns of report or reportextension `obj` (object `oi`) whose source is a member a Decimal or Integer field does not
/// have, `"Dq. Row".Qty.Foo` (corpus must-not-compile 3840-report-column-dotted-qualifier-three-part.al:1; the other shapes
/// assumption `report-column-field-member`). The source is `<item>.<field>.<member>`, or `<member>()` in a column without
/// property, where the item is the column's own data item or one it is nested in (in a reportextension: the data item whose
/// `add` holds the column), the field is one the item's table declares, and the column states no property but Caption or
/// IncludeCaption. Every other shape keeps compiling.
pub(super) fn unknown_field_members(ws: &Workspace, oi: usize, obj: &ast::Object) -> Vec<UnknownMember> {
    let mut out = Vec::new();
    let file = ws.objects[oi].file;
    let dataset: Vec<ast::Section> = obj.sections().collect();
    if ws.objects[oi].kind == ObjKind::Report {
        let mut open: Vec<(ast::Section, Vec<ast::Section>)> = dataset.into_iter().map(|s| (s, Vec::new())).collect();
        while let Some((section, mut items)) = open.pop() {
            if section.name().eq_ignore_ascii_case("dataitem") {
                items.push(section.clone());
                for column in section.sections() {
                    judge_column(ws, file, &column, &items, &mut out);
                }
            }
            open.extend(section.sections().map(|s| (s, items.clone())));
        }
        return out;
    }
    let Some(base) = ws.extension_target(oi).filter(|&b| !ws.is_dependency(b)) else {
        return out;
    };
    let base_file = ws.objects[base].file;
    let mut open = dataset;
    while let Some(section) = open.pop() {
        if section.name().eq_ignore_ascii_case("add") {
            let Some(anchor) = section.args().first().map(|a| ast::unquote_ident(a)) else {
                continue;
            };
            let Some(item) = data_item_named(&ws.object_ast(base), &anchor) else {
                continue;
            };
            for column in section.sections() {
                judge_column(ws, base_file, &column, std::slice::from_ref(&item), &mut out);
            }
        }
        open.extend(section.sections());
    }
    out
}

/// The data item `name` of report `obj`.
fn data_item_named(obj: &ast::Object, name: &str) -> Option<ast::Section> {
    let mut open: Vec<ast::Section> = obj.sections().collect();
    while let Some(section) = open.pop() {
        if section.name().eq_ignore_ascii_case("dataitem")
            && section
                .args()
                .first()
                .is_some_and(|a| ast::unquote_ident(a).eq_ignore_ascii_case(name))
        {
            return Some(section);
        }
        open.extend(section.sections());
    }
    None
}

/// Adds `column` to `out` when its source is an unknown member of a field of one of `items` (the data items the column may
/// name, whose tables resolve from `file`).
fn judge_column(
    ws: &Workspace,
    file: usize,
    column: &ast::Section,
    items: &[ast::Section],
    out: &mut Vec<UnknownMember>,
) {
    if !column.name().eq_ignore_ascii_case("column") || column.args_raw().len() != 2 {
        return;
    }
    let properties: Vec<String> = column.properties().map(|p| p.name().to_ascii_lowercase()).collect();
    if !properties.iter().all(|p| p == "caption" || p == "includecaption") {
        return;
    }
    let source = ColumnSource::of(column);
    let [qualifier, field, member] = source.written.as_slice() else {
        return;
    };
    let mut member = member.trim();
    if let Some(callee) = member.strip_suffix("()") {
        if !properties.is_empty() {
            return;
        }
        member = callee.trim_end();
    }
    if !is_name(qualifier.trim()) || !is_name(field.trim()) || !is_name(member) {
        return;
    }
    let qualifier = ast::unquote_ident(qualifier.trim());
    let Some(item) = items.iter().rev().find(|i| {
        i.args()
            .first()
            .is_some_and(|a| ast::unquote_ident(a).eq_ignore_ascii_case(&qualifier))
    }) else {
        return;
    };
    let Some(table) = crate::types::section_object_name(item, 1) else {
        return;
    };
    let Some(t) = table_object(ws, file, &table).filter(|&t| !ws.is_dependency(t)) else {
        return;
    };
    let member = ast::unquote_ident(member);
    let Some(type_name) = number_field(&ws.object_ast(t), &ast::unquote_ident(field.trim())) else {
        return;
    };
    if !has_method(type_name, &member) {
        out.push(UnknownMember {
            column: column.clone(),
            type_name,
            member,
        });
    }
}

/// `Decimal` or `Integer` when table `table` declares the field `name` with that type and without ObsoleteState, Access or
/// Enabled. Read from the syntax: `alcodes.rs` has no member table, so `FieldInfo` is not at hand.
fn number_field(table: &ast::Object, name: &str) -> Option<&'static str> {
    let field = table
        .sections()
        .filter(|s| s.name().eq_ignore_ascii_case("fields"))
        .flat_map(|s| s.sections().collect::<Vec<_>>())
        .find(|f| {
            f.name().eq_ignore_ascii_case("field")
                && f.args_raw()
                    .get(1)
                    .is_some_and(|a| ast::unquote_ident(a.trim()).eq_ignore_ascii_case(name))
        })?;
    let other_code = |p: &str| {
        ["obsoletestate", "access", "enabled"]
            .iter()
            .any(|o| p.eq_ignore_ascii_case(o))
    };
    if field.properties().any(|p| other_code(&p.name())) {
        return None;
    }
    let ty = field.args_raw().get(2)?.trim().to_string();
    ["Decimal", "Integer"].into_iter().find(|t| ty.eq_ignore_ascii_case(t))
}

/// Whether the catalog has a method `name` of type `ty`, in any version.
fn has_method(ty: &str, name: &str) -> bool {
    let catalog = al_builtins::catalog::Catalog::shared();
    !catalog.overloads(ty, name).is_empty() || !catalog.hidden(ty, name).is_empty()
}

/// The columns declared directly in data item `item`.
fn column_sections(item: &RawItem) -> impl Iterator<Item = ast::Section> {
    item.section
        .sections()
        .filter(|c| c.name().eq_ignore_ascii_case("column"))
}

/// Whether report `cx.oi` takes the field for its columns qualified with their own data item's dotted name (`"Dq. Row".Qty`),
/// assumption `report-column-dotted-item-qualifier`, all or none: only when a column of the report names its own item's
/// dotted name, every column whose source has a qualifier with a dot is a shape corpus PR 1652 measures
/// ([`dotted_column_measured`]), and no reportextension that changes the run declares such a column. Otherwise every dotted
/// column keeps main's answer and the run is not flagged.
pub(super) fn dotted_columns_on(cx: &Context) -> bool {
    let items = &cx.layout.items;
    let tables: Vec<Option<usize>> = items.iter().map(|r| table_object(cx.ws, cx.file, &r.table)).collect();
    let mut own = false;
    for (i, raw) in items.iter().enumerate() {
        for c in column_sections(raw) {
            let source = ColumnSource::of(&c);
            if !source.dotted() {
                continue;
            }
            match dotted_column_measured(cx.members, items, &tables, i, &c, &source.parts) {
                Some(j) => own |= j == i,
                None => return false,
            }
        }
    }
    own && !cx
        .extensions
        .iter()
        .flat_map(|&e| crate::pages::column_sections(&cx.ws.object_ast(e)))
        .any(|c| ColumnSource::of(&c).dotted())
}

/// Whether the child item `child` states a DataItemLink of exactly one `Field = field(ParentField)` pair: the link of the
/// probe's child items (`DataItemLink = RowId = field(Id)`, :88 and :124 at cf6884b9).
fn linked_child(child: &RawItem) -> bool {
    let Some(link) = child
        .section
        .properties()
        .find(|p| p.name().eq_ignore_ascii_case("DataItemLink"))
    else {
        return false;
    };
    let text = link.value_text();
    let pairs = crate::scan::split_double(&text, ',');
    let [pair] = pairs.as_slice() else {
        return false;
    };
    let parts = crate::scan::split_double(pair, '=');
    let [_, other] = parts.as_slice() else {
        return false;
    };
    let other = other.trim();
    other.to_ascii_lowercase().starts_with("field(") && other.ends_with(')')
}

/// The data item that column `column` of item `i`, with source `parts` ([`ColumnSource`]), reads through a dotted qualifier,
/// when the column is a shape DataItemNamesDottedQualifier.al (corpus PR 1652 at cf6884b9) measures. The qualifier and the
/// field are written as declared, and:
/// - `Item.Field` of its own item where [`dotted_qualifier_measured`] holds;
/// - `Item.Field.ToUpper()` of its own item, a Text field with a Caption, a column without property (:84, value :236);
/// - `Parent.Field` of the item it is nested in directly, when the child's name holds a dot (`"Dq. Child"` :86) and it is a
///   [`linked_child`] (:88), a Text field with a Caption under exactly IncludeCaption = true (`CParentName` :90, labels :224,
///   values :250). This column keeps main's rule for another item's field (`caption_sources`).
///
/// Every other column with a dotted qualifier is no measured shape (`None`): a Decimal field of the parent (:91-92; served
/// with undotted names only, [`parent_fields`]), another type or column property, another case, an item that is not the
/// parent, a global variable.
fn dotted_column_measured(
    members: &crate::members::MemberTable,
    items: &[RawItem],
    tables: &[Option<usize>],
    i: usize,
    column: &ast::Section,
    parts: &[String],
) -> Option<usize> {
    let (qualifier, member, call) = match parts {
        [q, m] => (q, m, None),
        [q, m, call] => (q, m, Some(call.as_str())),
        _ => return None,
    };
    let j = items.iter().position(|r| r.name == *qualifier)?;
    let t = tables[j]?;
    let f = members[t].fields.iter().find(|f| f.name == *member)?;
    let measured = match call {
        None if j == i => dotted_qualifier_measured(f, t, column),
        None => {
            let text = items[i].parent == Some(j)
                && items[i].name.contains('.')
                && linked_child(&items[i])
                && dotted_text_measured(f, t, column, ColumnShape::IncludeCaption);
            // `Parent.Field` over a Decimal of the dotted parent (:91-92, line :250): the rule of `parent_fields`.
            let decimal = items[i].parent == Some(j)
                && tables[i].is_some_and(|ct| parent_column_measured(members, items, true, (i, j), (t, ct), f, column));
            text || decimal
        }
        Some("ToUpper()") => j == i && dotted_text_measured(f, t, column, ColumnShape::NoProperty),
        Some(_) => false,
    };
    measured.then_some(j)
}

/// Assumption `report-column-parent-field-format` (corpus PR 1652 at cf6884b9): parent fields :32 (no. 3, DecimalPlaces 0:3)
/// and :33 (no. 4, AutoFormatType 1), both with a Caption; columns :127-128 under exactly IncludeCaption = true; line :300. The
/// cell cannot tell the parent field's own rule from one by field number on the child's record (child no. 3 is the Text field
/// Note :54, no. 4 the Decimal Price with DecimalPlaces 0:4 :55), so `same_number`, the child table's field with the parent
/// field's number, must be the cell's: [`cell_note`] for the DecimalPlaces 0:3 field, [`cell_price`] for the AutoFormatType 1
/// field.
fn parent_field_measured(
    f: &FieldInfo,
    t: usize,
    same_number: Option<&FieldInfo>,
    ct: usize,
    column: &ast::Section,
) -> bool {
    let formats = field_formats(f);
    let counterpart = match (formats.0.as_deref(), formats.1.as_deref(), formats.2.as_deref()) {
        (None, None, Some("0:3")) => same_number.is_some_and(|c| cell_note(c, ct)),
        (Some("1"), None, None) => same_number.is_some_and(|c| cell_price(c, ct)),
        _ => false,
    };
    plain_own_field(f, t)
        && f.ty == crate::types::Ty::Decimal
        && field_prop(f, "Caption").is_some()
        && counterpart
        && column_shape(column) == Some(ColumnShape::IncludeCaption)
}

/// The probe's child field Price (:55): [`plain_own_field`], Decimal, a Caption, DecimalPlaces 0:4, no AutoFormatType or
/// AutoFormatExpression.
fn cell_price(f: &FieldInfo, ct: usize) -> bool {
    plain_own_field(f, ct)
        && f.ty == crate::types::Ty::Decimal
        && field_prop(f, "Caption").is_some()
        && field_formats(f) == (None, None, Some("0:4".to_string()))
}

/// The probe's child field Note (:54): [`plain_own_field`], Text, a Caption, no DecimalPlaces, AutoFormatType or
/// AutoFormatExpression.
fn cell_note(f: &FieldInfo, ct: usize) -> bool {
    plain_own_field(f, ct)
        && matches!(f.ty, crate::types::Ty::Text(_))
        && field_prop(f, "Caption").is_some()
        && field_formats(f) == (None, None, None)
}

/// Whether item `item` has a column `Item.Field` over field `name` under exactly IncludeCaption = true, both names as declared:
/// the probe's `CPrice` (:130) in the child, `DQty` and `DAmt` (:112-113) in the parent.
fn own_column_over(item: &RawItem, name: &str) -> bool {
    column_sections(item).any(|c| {
        ColumnSource::of(&c).qualified() == Some((item.name.as_str(), name))
            && column_shape(&c) == Some(ColumnShape::IncludeCaption)
    })
}

/// Whether child item `child` over table `ct` has the facts of the probe's child (table :46-55, item :86-92 and :122-130 at
/// cf6884b9): a [`linked_child`] (:88, :124), and exactly one Decimal field, the [`cell_price`], with its own column
/// ([`own_column_over`], `CPrice` :130).
fn probe_child_table(members: &crate::members::MemberTable, ct: usize, child: &RawItem) -> bool {
    let decimals: Vec<&FieldInfo> = members[ct]
        .fields
        .iter()
        .filter(|f| f.ty == crate::types::Ty::Decimal)
        .collect();
    let [price] = decimals.as_slice() else {
        return false;
    };
    // Price is no. 4 (:55): a parent field's number meets it only in the cell's numbering (corpus cell P6, another number,
    // would measure the rest).
    price.id == 4 && linked_child(child) && cell_price(price, ct) && own_column_over(child, &price.name)
}

/// Whether column `column` of item `i`, over field `f` of its parent `p`'s table `t`, is the probe's `Parent.Field` shape
/// (DataItemNamesDottedQualifier.al at cf6884b9): the parent a top-level item whose own column reads the same field
/// ([`own_column_over`], :111-113, :75-77), the parent's and the child's names both without a dot (:111, :122) or both with
/// one (:69, :86; `dotted_on`: [`dotted_columns_on`] holds for the report), the child a [`probe_child_table`] and
/// [`parent_field_measured`]. Every other shape keeps main's rule.
fn parent_column_measured(
    members: &crate::members::MemberTable,
    raw: &[RawItem],
    dotted_on: bool,
    (i, p): (usize, usize),
    (t, ct): (usize, usize),
    f: &FieldInfo,
    column: &ast::Section,
) -> bool {
    let same_number = members[ct].fields.iter().find(|cf| cf.id == f.id);
    raw[p].parent.is_none()
        && undotted(&raw[p].name) == undotted(&raw[i].name)
        && (undotted(&raw[p].name) || dotted_on)
        && probe_child_table(members, ct, &raw[i])
        && own_column_over(&raw[p], &f.name)
        && parent_field_measured(f, t, same_number, ct, column)
}

/// Marks each column of report `raw` whose source is `Parent.Field` of its direct parent, a top-level item, the parent's name
/// and both names as declared, where [`parent_column_measured`] holds: the parent field decides its `decimalformatter`
/// (`ir::MeasuredField::ParentField`). Every other column keeps main's rule.
pub(super) fn parent_fields(
    members: &crate::members::MemberTable,
    raw: &[RawItem],
    dotted_on: bool,
    items: &mut [ir::ReportItem],
) {
    for i in 0..items.len() {
        let Some(p) = raw[i].parent else {
            continue;
        };
        let (Some(t), Some(ct)) = (items[p].table, items[i].table) else {
            continue;
        };
        for (k, c) in column_sections(&raw[i]).enumerate().take(items[i].columns.len()) {
            let source = ColumnSource::of(&c);
            let Some((qualifier, member)) = source.qualified() else {
                continue;
            };
            if qualifier != raw[p].name {
                continue;
            }
            let Some(pos) = members[t].fields.iter().position(|f| f.name == member) else {
                continue;
            };
            if parent_column_measured(members, raw, dotted_on, (i, p), (t, ct), &members[t].fields[pos], &c) {
                let column = &mut items[i].columns[k];
                column.places_table = Some(t);
                column.places_field = Some(pos);
                column.measured_field = ir::MeasuredField::ParentField;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    type Parts = Option<(String, String)>;

    /// `ColumnSource::qualified` and `ast::Section::arg_name_parts(1)` (the reader it replaced in `caption_sources`) of column
    /// source `source`.
    fn both(source: &str) -> (Parts, Parts) {
        let src = format!("report 1 R {{ dataset {{ dataitem(A; T) {{ column(X; {source}) {{ }} }} }} }}");
        let parse = al_syntax::parse(&src, &Default::default());
        let root = ast::SourceFile::cast(parse.syntax()).unwrap();
        let c = root
            .syntax()
            .descendants()
            .filter_map(ast::Section::cast)
            .find(|s| s.name().eq_ignore_ascii_case("column"))
            .unwrap();
        let new = ColumnSource::of(&c)
            .qualified()
            .map(|(q, m)| (q.to_string(), m.to_string()));
        let old = c.arg_name_parts(1).and_then(|p| match p.as_slice() {
            [q, m] => Some((q.clone(), m.clone())),
            _ => None,
        });
        (new, old)
    }

    #[test]
    fn the_qualified_source_is_what_arg_name_parts_gave() {
        for source in [
            "A.F",
            "\"A. B\".F",
            "A.\"F x\"",
            "A . F",
            "A.F.G",
            "F",
            "A.F()",
            "A.F.ToUpper()",
            "'x'",
            "A.F + 1",
        ] {
            let (new, old) = both(source);
            assert_eq!(new, old, "{source}");
        }
    }

    /// The two known differences: a doubled quote in a quoted name is one quote (`ast::unquote_ident`, as the lexer reads a
    /// name), and a comment between the parts hides the source.
    #[test]
    fn the_qualified_source_differs_from_arg_name_parts_in_two_shapes() {
        let (new, _) = both("\"A \"\"x\"\"\".F");
        assert_eq!(new, Some(("A \"x\"".to_string(), "F".to_string())));
        let (new, old) = both("A /*c*/ .F");
        assert_eq!((new, old), (None, Some(("A".to_string(), "F".to_string()))));
    }
}
