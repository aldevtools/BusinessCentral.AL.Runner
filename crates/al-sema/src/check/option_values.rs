//! AL0383 and AL0132 for a `const(..)` or `filter(..)` that names an option or enum value the field does not have (al-runner
//! issue 11027). One rule, [`Checker::al_option_value`], for every place that names such a value: a `SubPageLink` of a part,
//! a `CalcFormula` where-condition, a `TableRelation` if-condition (a field of the table itself) and a `TableRelation`
//! where-condition (a field of the related table). Entry point: `al_option_value_places`.
//!
//! Measured with alc 30 on the symbols of BC 27.5, 28.5 and 29.0, and the single-quoted `const` cells also with alc 16.2, 17.0
//! and 18.0 (the compiler of BC 27, 28 and 29). All gave the same answer for every cell, in all five places. Pins: corpus must-not-compile 2276 (qualified
//! enum value, AL0132), 2277 (bare enum value, SubPageLink), 3109 (option const and filter, CalcFormula), corpus pull request
//! 2416 (5764 and 5765, TableRelation if); every other cell is a local run, summarized in the table of the pull request body. The rule:
//! - Operands: `filter(..)` is cut at `|`, `&` and `..` outside quotes of both kinds (`scan::filter_operands`), an operator `<>`
//!   is taken off an operand; a `const(..)` is one operand. A double-quoted operand is a name, also `"1"` and `"A|B"`; a
//!   single-quoted operand of a `filter(..)` is a text literal that alc accepts and does not judge; a `const('..')` that is one
//!   whole single-quoted literal is AL0204 (`Field type Option is not convertible to field type Text.`, an Enum shows its name).
//! - Option field: a name (any case) must equal a member; the blank `" "` and the nameless `""` are two members, each matched by
//!   its own text; a bare whole number up to 2147483647 (leading zeros allowed, as written) must be 0 up to the member count
//!   minus 1 (`-1` is refused, `-0` is 0); a larger number is a syntax error (AL0103), not judged here.
//! - Enum field: a name (any case) must be a value of the enum (`" "` too, matched exactly); an ordinal is never judged
//!   (alc takes `7` on a two-value enum).
//! - A qualified `Enum::Member` operand on an Enum field is judged against the named enum alone (AL0132), at every position,
//!   whatever the field's enum is (workspace, extended or from a dependency).
//! - A `TableRelation` where-condition names a field of the table the relation binds: `Workspace::relation_path_target`, as
//!   lowering binds it (a host of a namespace does not reach a table of another namespace without a using, alc: AL0185).
//!
//! What no run measured is left alone, as on main: other operators and wildcards, an empty `const()`, `""` on an enum, other
//! blank text, an enum with extensions or from a dependency app as the judged enum, a field of another type.

use super::*;
use crate::members::FieldInfo;
use crate::scan::unquote_double;

/// How a value is written.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum ValueKind {
    Const,
    Filter,
}

/// One operand of a `const(..)` or of a `filter(..)`.
#[derive(Debug, PartialEq, Eq)]
enum Piece {
    /// A bare or double-quoted member name, unquoted (a quoted number is a name too).
    Name(String),
    /// A bare whole number, as written, and its value.
    Ordinal(String, i64),
    /// `Enum::Member`, both unquoted.
    Qualified(String, String),
    /// A `const('..')` that is one whole single-quoted literal: a Text value, which no Option or Enum field takes.
    TextLiteral,
}

/// The pieces of the text between the parentheses of a `const(..)` or `filter(..)`; an operand no run measured is left out.
fn pieces(kind: ValueKind, raw: &str) -> Vec<Piece> {
    if kind == ValueKind::Const && is_text_literal(raw) {
        return vec![Piece::TextLiteral];
    }
    match kind {
        ValueKind::Const => vec![raw],
        ValueKind::Filter => crate::scan::filter_operands(raw),
    }
    .into_iter()
    .filter_map(piece)
    .collect()
}

/// One whole single-quoted literal (`'Z'`, `'A B'`, `''`), with no `'` inside (an escaped quote was not measured).
fn is_text_literal(raw: &str) -> bool {
    raw.trim()
        .strip_prefix('\'')
        .and_then(|t| t.strip_suffix('\''))
        .is_some_and(|inner| !inner.contains('\''))
}

/// The largest whole number alc reads (`2147483648` is AL0103, not AL0383).
const MAX_ORDINAL: i64 = i32::MAX as i64;

fn piece(text: &str) -> Option<Piece> {
    let t = text.trim();
    let t = t.strip_prefix("<>").map_or(t, str::trim);
    if t.get(..10).is_some_and(|head| head.eq_ignore_ascii_case("database::")) {
        return None;
    }
    // A single-quoted operand of a `filter(..)` is a text literal that alc accepts (`filter('A|Z')`); `pieces` handles `const('Z')`.
    if t.is_empty() || t.starts_with('\'') {
        return None;
    }
    if let Some((e, m)) = crate::pages::qualified_enum_value(t) {
        return Some(Piece::Qualified(e, m));
    }
    if t.len() >= 2 && t.starts_with('"') && t.ends_with('"') && !t[1..t.len() - 1].contains('"') {
        let inner = &t[1..t.len() - 1];
        // `""` and `" "` are members of an option; other blank text was not measured.
        let blank = inner.is_empty() || inner == " ";
        return (blank || !inner.trim().is_empty()).then(|| Piece::Name(unquote_double(t)));
    }
    let digits = t.strip_prefix('-').unwrap_or(t);
    if !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit()) {
        let magnitude: i64 = digits.parse().ok().filter(|v| *v <= MAX_ORDINAL)?;
        let value = if t.starts_with('-') { -magnitude } else { magnitude };
        return Some(Piece::Ordinal(t.to_string(), value));
    }
    let ident = t.chars().all(|c| c.is_alphanumeric() || c == '_') && !t.starts_with(|c: char| c.is_ascii_digit());
    ident.then(|| Piece::Name(t.to_string()))
}

/// Where a diagnostic goes: the object's file and the offset of the property's section or field.
#[derive(Clone, Copy)]
pub(crate) struct Site {
    pub file: usize,
    pub offset: usize,
}

impl<'a> Checker<'a> {
    /// The rule: the findings (code, message) for `raw`, the text between the parentheses of a `kind(..)` the condition on
    /// `field` of a table written in file `field_file`; `from` resolves a qualified enum name.
    fn option_value_findings(
        &self,
        from: usize,
        field: &FieldInfo,
        field_file: usize,
        kind: ValueKind,
        raw: &str,
    ) -> Vec<(&'static str, String)> {
        let not_defined = |text: &str| {
            (
                "AL0383",
                format!("The option value '{text}' is not defined on field '{}'.", field.name),
            )
        };
        // alc 16.2, 17.0 and 18.0, all five places: `const('Z')` on an Option shows `Option`, on an Enum the enum's name.
        let not_text = |ty: &str| {
            (
                "AL0204",
                format!("Field type {ty} is not convertible to field type Text."),
            )
        };
        let mut out = Vec::new();
        if !matches!(&field.ty, Ty::Enum(_)) && !matches!(&field.ty, Ty::Option(m) if !m.is_empty()) {
            return out;
        }
        for p in pieces(kind, raw) {
            match (&field.ty, p) {
                (Ty::Option(members), Piece::Name(n)) if !members.is_empty() => {
                    if !members.iter().any(|m| m.eq_ignore_ascii_case(&n)) {
                        out.push(not_defined(&n));
                    }
                }
                (Ty::Option(members), Piece::Ordinal(text, v)) if !members.is_empty() => {
                    if v < 0 || v as usize >= members.len() {
                        out.push(not_defined(&text));
                    }
                }
                (Ty::Enum(enum_name), Piece::Name(n)) => {
                    let Some(ei) = self.judged_enum(field_file, enum_name).filter(|_| !n.is_empty()) else {
                        continue;
                    };
                    if !self.members[ei]
                        .enum_values
                        .iter()
                        .any(|(_, v)| v.eq_ignore_ascii_case(&n))
                    {
                        out.push(not_defined(&n));
                    }
                }
                (Ty::Option(members), Piece::TextLiteral) if !members.is_empty() => out.push(not_text("Option")),
                (Ty::Enum(enum_name), Piece::TextLiteral) => {
                    if let Some(ei) = self.judged_enum(field_file, enum_name) {
                        out.push(not_text(&self.ws.objects[ei].name));
                    }
                }
                (Ty::Enum(_), Piece::Qualified(e, m)) => {
                    let Some(ei) = self.judged_enum(from, &e) else { continue };
                    if !self.members[ei]
                        .enum_values
                        .iter()
                        .any(|(_, v)| v.eq_ignore_ascii_case(&m))
                    {
                        let shown = crate::alcodes::quoted_if_needed(&self.ws.objects[ei].name);
                        out.push(("AL0132", format!("'{shown}' does not contain a definition for '{m}'")));
                    }
                }
                _ => {}
            }
        }
        out
    }

    /// The enum `name` of file `file`, when its values are all known: of the workspace, and no extension adds to it.
    fn judged_enum(&self, file: usize, name: &str) -> Option<usize> {
        let ei = self.resolve_quiet(file, ObjKind::Enum, name)?;
        (!self.ws.is_dependency(ei) && self.ws.extensions_of(ei).is_empty()).then_some(ei)
    }

    /// Report the findings of the rule for one condition at `site`.
    pub(crate) fn al_option_value(
        &mut self,
        site: Site,
        field: &FieldInfo,
        field_file: usize,
        kind: ValueKind,
        raw: &str,
    ) {
        for (code, message) in self.option_value_findings(site.file, field, field_file, kind, raw) {
            self.diags.push(Diagnostic {
                file: self.ws.files[site.file].path.clone(),
                app: self.ws.files[site.file].app,
                offset: site.offset,
                code,
                message,
            });
        }
    }

    /// The field `name` of table `ti` and the file of the table that declares it.
    fn condition_field(&self, ti: usize, name: &str) -> Option<(FieldInfo, usize)> {
        let f = self.members[ti].field(name)?.clone();
        let file = self.ws.objects[f.declared_in.unwrap_or(ti)].file;
        Some((f, file))
    }

    /// The rule for every place of object `oi` that names an option or enum value: the `SubPageLink` of a part of a page and the
    /// `TableRelation` and `CalcFormula` of a field of a table or table extension.
    pub(crate) fn al_option_value_places(&mut self, oi: usize, obj: &ast::Object) {
        if self.ws.is_dependency(oi) {
            return;
        }
        match self.ws.objects[oi].kind {
            ObjKind::Page => self.sub_page_link_values(oi, obj),
            ObjKind::Table | ObjKind::TableExtension => self.field_condition_values(oi, obj),
            _ => {}
        }
    }

    fn sub_page_link_values(&mut self, oi: usize, obj: &ast::Object) {
        let file = self.ws.objects[oi].file;
        for sec in crate::pages::control_sections(obj) {
            if !sec.name().eq_ignore_ascii_case("part") {
                continue;
            }
            let Some(text) = sec
                .properties()
                .find(|p| p.name().eq_ignore_ascii_case("SubPageLink"))
                .map(|p| p.value_text())
            else {
                continue;
            };
            let Some(part) = sec
                .args()
                .get(1)
                .and_then(|n| self.resolve_quiet(file, ObjKind::Page, n))
            else {
                continue;
            };
            let Some(ti) = self
                .source_table(part)
                .and_then(|t| self.resolve_quiet(self.ws.objects[part].file, ObjKind::Table, &t))
            else {
                continue;
            };
            let site = Site {
                file,
                offset: usize::from(sec.syntax().text_range().start()),
            };
            for item in crate::scan::split_trimmed(&text, ',') {
                let Ok((left, kind, inner)) = crate::pages::split_link_entry(&item) else {
                    continue;
                };
                let kind = match kind.as_str() {
                    "const" => ValueKind::Const,
                    "filter" => ValueKind::Filter,
                    _ => continue,
                };
                if let Some((field, field_file)) = self.condition_field(ti, &left) {
                    self.al_option_value(site, &field, field_file, kind, inner);
                }
            }
        }
    }

    fn field_condition_values(&mut self, oi: usize, obj: &ast::Object) {
        let file = self.ws.objects[oi].file;
        let own = match self.ws.objects[oi].kind {
            ObjKind::Table => Some(oi),
            _ => self.ws.extension_target(oi),
        };
        for fields in obj.sections().filter(|s| s.name().eq_ignore_ascii_case("fields")) {
            for f in fields.sections().filter(|f| f.name().eq_ignore_ascii_case("field")) {
                let prop = |n: &str| {
                    f.properties()
                        .find(|p| p.name().eq_ignore_ascii_case(n))
                        .map(|p| p.value_text())
                };
                let site = Site {
                    file,
                    offset: usize::from(f.syntax().text_range().start()),
                };
                if let Some(text) = prop("TableRelation") {
                    self.table_relation_values(site, own, &text);
                }
                if let Some(text) = prop("CalcFormula") {
                    self.calc_formula_values(site, &text);
                }
            }
        }
    }

    fn table_relation_values(&mut self, site: Site, own: Option<usize>, text: &str) {
        let Some(arms) = crate::relation::parse_lenient(text) else {
            return;
        };
        for arm in arms {
            for (i, (name, _)) in arm.conditions.iter().enumerate() {
                let kind = if arm.filter_conditions[i] {
                    ValueKind::Filter
                } else {
                    ValueKind::Const
                };
                if let Some((field, field_file)) = own.and_then(|ti| self.condition_field(ti, name)) {
                    self.al_option_value(site, &field, field_file, kind, &arm.condition_raw[i]);
                }
            }
            let Some(ti) = (match self.ws.relation_path_target(site.file, &arm.path) {
                Some((t, None)) => Some(t),
                Some((t, Some(name))) => self.members[t].field(name).map(|_| t),
                None => None,
            }) else {
                continue;
            };
            for w in arm.wheres.iter().flatten() {
                let crate::relation::ParsedWhere::Value {
                    related, filter, raw, ..
                } = w
                else {
                    continue;
                };
                let kind = if *filter { ValueKind::Filter } else { ValueKind::Const };
                if let Some((field, field_file)) = self.condition_field(ti, related) {
                    self.al_option_value(site, &field, field_file, kind, raw);
                }
            }
        }
    }

    fn calc_formula_values(&mut self, site: Site, text: &str) {
        use crate::calcformula::CondValue;
        let Ok(formula) = crate::calcformula::parse(text) else {
            return;
        };
        // As lowering resolves a CalcFormula source (lower/tables.rs).
        let Resolution::Found(ti) = self.ws.resolve_ref(site.file, ObjKind::Table, &formula.table_path) else {
            return;
        };
        for c in &formula.conds {
            let (kind, raw) = match &c.value {
                CondValue::Const(t) => (ValueKind::Const, t),
                CondValue::Filter(t) => (ValueKind::Filter, t),
                _ => continue,
            };
            if let Some((field, field_file)) = self.condition_field(ti, &c.field) {
                self.al_option_value(site, &field, field_file, kind, raw);
            }
        }
    }
}
