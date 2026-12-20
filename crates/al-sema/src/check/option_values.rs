//! AL0383 and AL0132 for a `const(..)` or `filter(..)` that names an option or enum value the field does not have (al-runner
//! issue 11027). One rule, [`Checker::al_option_value`], for every place that names such a value: a `SubPageLink` of a part,
//! a `CalcFormula` where-condition, a `TableRelation` if-condition (a field of the table itself) and a `TableRelation`
//! where-condition (a field of the related table). Entry point: `al_option_value_places`.
//!
//! Measured with alc 30 on the symbols of BC 27.5, 28.5 and 29.0 (the same answer on all three; the table is in the hand-off
//! `al0383-11027.md`), for the five places above and Option and Enum fields: corpus must-not-compile 2276 (qualified enum value,
//! AL0132), 2277 (bare enum value, SubPageLink), 3109 (option const and filter, CalcFormula), corpus pull request 2416 (5764 and
//! 5765, TableRelation if). The rule:
//! - Option field: a member name (bare or quoted, any case) must equal one of the members; the blank `" "` and the nameless
//!   `""` are two members, each matched by its own text; an ordinal must be 0 up to the member count minus 1 (`-1` is refused).
//! - Enum field: a member name (any case) must be a value of the enum (`" "` too, matched exactly); an ordinal is never
//!   judged (alc takes `7` on a two-value enum); a qualified `Enum::Member` is judged against the named enum, AL0132.
//! - `filter(..)` is judged piece by piece: pieces split at `|`, `&` and `..`, an operator `<>` taken off a piece.
//!
//! What no run measured is left alone, as on main: other operators and wildcards, a single-quoted literal, an empty `const()`,
//! `""` on an enum, a quoted number, an enum with extensions or from a dependency app.

use super::*;
use crate::members::FieldInfo;
use crate::scan::unquote_double;

/// How a value is written.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum ValueKind {
    Const,
    Filter,
}

/// One value of a `const(..)` or of one piece of a `filter(..)`.
#[derive(Debug, PartialEq, Eq)]
enum Piece {
    /// A bare or quoted member name, unquoted.
    Name(String),
    /// A whole number as written.
    Ordinal(String),
    /// `Enum::Member`, both unquoted.
    Qualified(String, String),
}

/// The pieces of the text between the parentheses of a `const(..)` or `filter(..)`; a piece no run measured is left out.
fn pieces(kind: ValueKind, raw: &str) -> Vec<Piece> {
    let raw = raw.trim();
    if raw.len() >= 10 && raw[..10].eq_ignore_ascii_case("database::") {
        return Vec::new();
    }
    if let Some((e, m)) = crate::pages::qualified_enum_value(raw) {
        return vec![Piece::Qualified(e, m)];
    }
    let texts: Vec<&str> = match kind {
        ValueKind::Const => vec![raw],
        ValueKind::Filter => split_filter(raw),
    };
    texts.into_iter().filter_map(piece).collect()
}

/// `A|B`, `A..B`, `<>A&<>B` cut at `|`, `&` and `..` outside double quotes.
fn split_filter(raw: &str) -> Vec<&str> {
    let (mut out, mut start, mut quote) = (Vec::new(), 0, false);
    let b = raw.as_bytes();
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'"' => quote = !quote,
            b'|' | b'&' if !quote => {
                out.push(&raw[start..i]);
                start = i + 1;
            }
            b'.' if !quote && b.get(i + 1) == Some(&b'.') => {
                out.push(&raw[start..i]);
                start = i + 2;
                i += 1;
            }
            _ => {}
        }
        i += 1;
    }
    out.push(&raw[start..]);
    out
}

fn piece(text: &str) -> Option<Piece> {
    let t = text.trim();
    let t = t.strip_prefix("<>").map_or(t, str::trim);
    let ident = |s: &str| !s.is_empty() && s.chars().all(|c| c.is_alphanumeric() || c == '_');
    let digits = |s: &str| !s.is_empty() && s.len() <= 9 && s.chars().all(|c| c.is_ascii_digit());
    if t.len() >= 2 && t.starts_with('"') && t.ends_with('"') && !t[1..t.len() - 1].contains('"') {
        let inner = &t[1..t.len() - 1];
        // `""` and `" "` are members of an option; a quoted number, or other blank text, was not measured.
        let blank = inner.is_empty() || inner == " ";
        return (blank || !(digits(inner) || inner.trim().is_empty())).then(|| Piece::Name(unquote_double(t)));
    }
    if digits(t) && (t == "0" || !t.starts_with('0')) {
        return Some(Piece::Ordinal(t.to_string()));
    }
    if let Some(n) = t.strip_prefix('-')
        && digits(n)
        && !n.starts_with('0')
    {
        return Some(Piece::Ordinal(t.to_string()));
    }
    (ident(t) && !t.chars().all(|c| c.is_ascii_digit())).then(|| Piece::Name(t.to_string()))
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
        let mut out = Vec::new();
        for p in pieces(kind, raw) {
            match (&field.ty, p) {
                (Ty::Option(members), Piece::Name(n)) if !members.is_empty() => {
                    if !members.iter().any(|m| m.eq_ignore_ascii_case(&n)) {
                        out.push(not_defined(&n));
                    }
                }
                (Ty::Option(members), Piece::Ordinal(o)) if !members.is_empty() => {
                    if o.starts_with('-') || o.parse::<usize>().is_ok_and(|v| v >= members.len()) {
                        out.push(not_defined(&o));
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

    /// The table a relation or formula source `path` names (a table, or with `with_field` a table and its field).
    fn source_table_of(&self, file: usize, path: &[String], with_field: bool) -> Option<usize> {
        [path.len(), path.len().saturating_sub(1)]
            .into_iter()
            .take(if with_field { 2 } else { 1 })
            .filter(|n| *n > 0)
            .find_map(|n| match self.ws.resolve_ref(file, ObjKind::Table, &path[..n]) {
                Resolution::Found(i) => Some(i),
                _ => None,
            })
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
            let Some(ti) = self.source_table_of(site.file, &arm.path, true) else {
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
        let Some(ti) = self.source_table_of(site.file, &formula.table_path, false) else {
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
