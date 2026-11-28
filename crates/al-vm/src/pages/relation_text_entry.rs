//! A TestPage SetValue of a text into a control with a TableRelation: which row's key the control takes, or the error it
//! raises (al-runner issues 8339 and 9336).
//!
//! Corpus PR 1646 (merged at 7d871c61, tests/al-language/testpage/SetValueTableRelation.al) and its follow-up corpus PR 1665
//! (open, SetValueTableRelationMore.al), not pinned yet (assumption `test-page-set-value-table-relation`), measure related
//! tables whose primary key is one Code field stored as text, with no CaptionML, in an English session; line numbers below
//! are SetValueTableRelation.al's unless named:
//! - a Text or Code variable of a Card without a source table or of a report's request page, related to the table or its
//!   key field, takes the stored key of the first key in key order (inside the relation's filter, for a Text variable)
//!   that starts with the text, case ignored, also when the control held a value, the table has captions, or an exact
//!   key outside the filter is the same text (:408, :457, :958, :1010, :1248, :1269; More :365-:380, :441, :504, :547,
//!   :598, :900); else an exact key outside the filter, as typed (:494, :984; More :411, :669); else it fails with the
//!   does-not-exist error naming the captions and the Code-converted text, the control keeps its value and OnValidate does
//!   not run (:432, :469, :506, :1023, :1035, :1048, :1159, :1210; More :395, :426, :489, :525, :572, :619, :684); a blank
//!   entry is taken (:1070). The filter is one `where(Field = const(x))` on a Boolean (:482-:506) or a Text field (More
//!   :654-:699);
//! - a Text variable related to a field in no key fails every entry, the blank one on a Card too, with the primary-key error
//!   (:519-:567, :1082; More :457);
//! - a Code table field on a Card over its source table, related to the table or its key field, completes a prefix the same
//!   way (:606, :1196; More :737, :755, :791, :837); its exact key, no-row error, blank entry, filtered relation and captions
//!   were main's answer already (:580, :619, :1101, :1170, :1183, :1227; More :773, :853).
//!
//! Outside these shapes a Text variable refuses (main refused it too, al-runner issue 8339), and a Code variable and a table
//! field keep main's path: a Code variable with a where() or related to a field in no key, a lower-case exact key inside a
//! filter, another key, filter, page or control kind, a non-English session, a padded text, and a key longer than the
//! control. A relation, without a condition, to one table with `TableType = Temporary` keeps its path: such a table stores
//! no row a value could be taken from.
//!
//! Entry point: `relation_text_entry` (by `control_set_value`).

use super::relation_lookup::{simple_relation, tables_named};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_data::{CodeStorage, TableDef};

/// The refusal of a Text variable's entry outside the cells corpus PR 1646 measures.
const UNMEASURED: &str =
    "SetValue of a text into a page variable with a TableRelation, in a shape corpus PR 1646 does not measure";

/// A variable control's relation in a shape a cell measures (`measured_relation`).
enum Shape {
    /// To the table (its primary key).
    Bare,
    /// To the table's key field by name (`"Table"."Code"`).
    KeyField,
    /// To the table with one `where(Field = const(x))` on a Boolean or Text field outside the key.
    Filtered(FieldFilter),
    /// To the field at this position, which is in no key.
    NonKey(usize),
}

/// The related table of a variable control and the facts of its relation that the cells read.
struct Related {
    table: Arc<TableDef>,
    /// The position of the one primary key field (Code, stored as text).
    key: usize,
    shape: Shape,
}

/// A text filter on field `field`.
fn field_filter(field: usize, expr: FilterExpr) -> FieldFilter {
    FieldFilter {
        lang: al_builtins::filter::filter_language(),
        field,
        expr,
        group: 0,
    }
}

impl Session {
    /// Before a SetValue writes control `idx`: replaces the text in `args` by the related row's key, raises the related
    /// table's error, refuses, or leaves the entry as it is (module doc).
    pub(super) fn relation_text_entry(&mut self, st: &St, idx: usize, args: &mut [Value]) -> Result<(), Signal> {
        let Some(value) = args.first() else {
            return Ok(());
        };
        let typed = match value {
            Value::Text(t) | Value::Code(t) => Some(t.to_string()),
            _ => None,
        };
        let blank = typed.as_ref().is_some_and(|t| t.trim().is_empty());
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let own = match c.prop("tablerelation") {
            Some(ir::PropVal::Lit(t)) => Some(Some(t.clone())),
            Some(_) => Some(None),
            None => None,
        };
        match (&c.binding, own) {
            (ir::Binding::Var(_) | ir::Binding::BaseVar(_), Some(text)) => {
                if text.as_deref().is_some_and(|t| relates_to_temporary_table(&engine, t)) {
                    return Ok(());
                }
                let ty = self.control_type(st, idx, value);
                let text_variable = matches!(ty, Some(RtType::Text(_)));
                match ty {
                    Some(ty @ (RtType::Text(_) | RtType::Code(_))) if self.measured_variable_page(st, idx) => {
                        self.variable_entry(st, idx, typed.as_deref(), &ty, text.as_deref(), args)
                    }
                    _ if text_variable && !blank => unsupported(
                        "SetValue of a text into a Text page variable with a TableRelation (whether BC takes the related row's stored value is not pinned)",
                    ),
                    _ => Ok(()),
                }
            }
            (ir::Binding::Field(pos), None) => match typed {
                Some(typed) if !blank => self.field_prefix_entry(st, idx, *pos, &typed, args),
                _ => Ok(()),
            },
            _ => Ok(()),
        }
    }

    /// The pages of the measured variable cells: a Card without a source table opened on its own (not as a part), or a
    /// report's request page; the control the object's own, bound to its own variable, which no extension modifies.
    fn measured_variable_page(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let card = self.is_card(st) && !self.has_source(st) && !self.is_request_page(st);
        matches!(c.binding, ir::Binding::Var(_))
            && c.owner.is_none()
            && c.ext_triggers.is_empty()
            && c.ext_replaced.is_empty()
            && st.borrow().host.is_none()
            && (card || self.is_request_page(st))
    }

    /// The entry `typed` (`None`: a value that is no text) into a variable control of type `ty` related by `text` (`None`:
    /// a computed relation), on a measured page (module doc).
    fn variable_entry(
        &mut self,
        st: &St,
        idx: usize,
        typed: Option<&str>,
        ty: &RtType,
        text: Option<&str>,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        let text_variable = matches!(ty, RtType::Text(_));
        let blank = typed.is_some_and(|t| t.trim().is_empty());
        // Outside the cells: a Text variable refuses (main refused it), a Code variable and a blank entry keep main's path.
        let outside = || {
            if text_variable && !blank {
                unsupported(UNMEASURED)
            } else {
                Ok(())
            }
        };
        let (Some(typed), Some(text)) = (typed, text) else {
            return outside();
        };
        let Some(related) = self.measured_relation(text, text_variable)? else {
            return outside();
        };
        let english = al_builtins::format::FormatCtx::language(self) == 1033;
        let key = related.key;
        let length = |t: &RtType| match t {
            RtType::Text(n) | RtType::Code(n) => *n,
            _ => None,
        };
        let key_length = length(&related.table.fields[key].ty);
        let fits = |n: Option<u32>| n.is_none_or(|n| Value::text_len(typed) <= n as usize);
        if let Shape::NonKey(field) = related.shape {
            // NameVar_* (:519-:567), NameVar_Blank (:1082) and RequestName_Exact (SetValueTableRelationMore.al:457): a Text
            // variable from an empty control; the blank entry on a Card's.
            let empty = matches!(self.control_value(st, idx)?, Value::Text(t) | Value::Code(t) if t.is_empty());
            if !(english && empty && fits(length(ty))) || (blank && self.is_request_page(st)) {
                return outside();
            }
            assume(Assumption::TestPageSetValueTableRelation);
            let msg = format!(
                "The following field must be included into the table's primary key: Field: {} Table: {}",
                related.table.fields[field].name, related.table.name
            );
            return Err(self.relation_entry_error(st, idx, msg)?);
        }
        // A blank entry is taken and OnValidate runs (TextVar_Blank :1070), as main did.
        if blank {
            return Ok(());
        }
        // The completed key must fit the control: its length at least the key field's.
        let holds_key = match (length(ty), key_length) {
            (None, _) => true,
            (Some(c), Some(k)) => c >= k,
            (Some(_), None) => false,
        };
        let Ok(Value::Code(upper)) = ops::convert(Value::Text(typed.into()), &RtType::Code(None)) else {
            return outside();
        };
        let upper = upper.to_string();
        if !(english && typed == typed.trim() && fits(length(ty)) && fits(key_length) && holds_key) {
            return outside();
        }
        let filter = match &related.shape {
            Shape::Filtered(f) => Some(f.clone()),
            _ => None,
        };
        let exact = field_filter(key, FilterExpr::Eq(Value::Code(upper.clone().into())));
        let exact = self.related_exists(None, &related.table, &[exact])?;
        // A Code variable held the upper-cased text of an exact key before this rule: the same value, read as main read it.
        if exact && !text_variable {
            return Ok(());
        }
        self.unseeded_read(
            &related.table,
            false,
            "the TableRelation completion of a TestPage entry",
        )?;
        let from = field_filter(key, FilterExpr::Range(Some(Value::Code(upper.clone().into())), None));
        let filters: Vec<FieldFilter> = filter.iter().cloned().chain(std::iter::once(from)).collect();
        let first = self
            .related_first(None, &related.table, &filters)?
            .map(|row| key_text(&row[key]))
            .filter(|k| k.starts_with(&upper));
        match first {
            // The first key in key order inside the filter that starts with the text, case ignored, gives its stored key
            // (:408, :457, :958, :971, :1010, :1248, :1269; SetValueTableRelationMore.al:380, :441, :547, :598, :699, :884), also
            // beside an exact key outside the filter (SetValueTableRelationMore.al:900). A lower-case exact key inside a filter
            // is not measured.
            Some(found) => {
                if filter.is_some() && typed != upper && found == upper {
                    return outside();
                }
                assume(Assumption::TestPageSetValueTableRelation);
                args[0] = Value::Text(found.into());
                Ok(())
            }
            // Else an exact key outside the filter is taken as typed (:494, :984; SetValueTableRelationMore.al:411, :669).
            None if exact => {
                assume(Assumption::TestPageSetValueTableRelation);
                args[0] = Value::Text(typed.into());
                Ok(())
            }
            // Else the does-not-exist error with the captions and the Code-converted text (:432, :469, :506, :997, :1023,
            // :1035, :1159, :1210; SetValueTableRelationMore.al:395, :426, :489, :525, :572, :619, :684); the control keeps
            // its value (:1048; SetValueTableRelationMore.al:572).
            None => {
                assume(Assumption::TestPageSetValueTableRelation);
                let mut row = vec![Value::Null; related.table.fields.len()];
                row[key] = Value::Code(upper.into());
                let msg = format!(
                    "The {} does not exist. Identification fields and values: {}",
                    self.caption(&related.table),
                    self.identification(&related.table, &row)?
                );
                Err(self.relation_entry_error(st, idx, msg)?)
            }
        }
    }

    /// The related table of a variable control's relation `text` and its shape, if a cell measures it: the bare table or
    /// `Table.Field` of its key field; on a Text variable (`text_variable`) also `Table.Field` of a field in no key, its
    /// captions its names, and the bare table with one `where(Field = const(x))` on a stored Boolean or Text field outside
    /// the key, `x` a plain value. The table is one of the workspace whose primary key is one Code field stored as text, with
    /// no CaptionML on the table or that field.
    fn measured_relation(&self, text: &str, text_variable: bool) -> Result<Option<Related>, Signal> {
        let head = before_where(text);
        let Some((table_name, field_name)) = simple_relation(head) else {
            return Ok(None);
        };
        let engine = self.engine();
        let tables = tables_named(&engine, &table_name);
        let [object] = tables.as_slice() else {
            return Ok(None);
        };
        let Some(table) = engine.tables[*object].clone() else {
            return Ok(None);
        };
        let key = match table.keys.first().map(Vec::as_slice) {
            Some([k]) if matches!(table.fields[*k].ty, RtType::Code(_)) => *k,
            _ => return Ok(None),
        };
        if table.fields[key].code_storage != CodeStorage::Text
            || declares_caption_ml(&engine.program.objects[*object].properties)
            || caption_ml_of_field(&engine, *object, key)
        {
            return Ok(None);
        }
        let named = |pos: usize| self.field_caption(&table, pos) == table.fields[pos].name;
        let position = |n: &str| table.fields.iter().position(|f| f.name.eq_ignore_ascii_case(n));
        let wheres = text[head.len()..].trim();
        let shape = match (field_name.map(|n| position(&n)), wheres.is_empty()) {
            (None, true) => Shape::Bare,
            (Some(Some(p)), true) if p == key => Shape::KeyField,
            (Some(Some(p)), true) if text_variable && table.keys.iter().all(|k| !k.contains(&p)) => {
                let table_named = self.caption(&table) == table.name;
                if !(named(p) && named(key) && table_named) || caption_ml_of_field(&engine, *object, p) {
                    return Ok(None);
                }
                Shape::NonKey(p)
            }
            (None, false) if text_variable => {
                let Some((name, constant)) = one_const_where(wheres) else {
                    return Ok(None);
                };
                let Some(p) = position(&name) else {
                    return Ok(None);
                };
                let class = engine.field_facts[table.object as usize][p].class;
                // Measured on a Boolean (:482-:506) and a Text field (SetValueTableRelationMore.al:654-:699).
                let kind = matches!(table.fields[p].ty, RtType::Boolean | RtType::Text(_));
                let plain = !constant.contains(['*', '|', '&', '<', '>', '=', '@', '?', '.']);
                if p == key || class != ir::FieldClass::Normal || !table.fields[p].stored || !kind || !plain {
                    return Ok(None);
                }
                let expr = self
                    .parse_filter_text(&constant, &table.fields[p].ty)
                    .map_err(|e| Signal::unsupported(format!("where() of a page control's TableRelation: {e}")))?;
                Shape::Filtered(field_filter(p, expr))
            }
            _ => return Ok(None),
        };
        Ok(Some(Related { table, key, shape }))
    }

    /// The error of a variable control's refused entry: `msg` in the frame of a validation error, no Refresh hint, code
    /// TestValidation (SetValueTableRelation.al:432 TextVar_NoRow, :519 NameVar_Exact).
    fn relation_entry_error(&mut self, st: &St, idx: usize, msg: String) -> Result<Signal, Signal> {
        let caption = self.control_caption(st, idx)?;
        let frame = self.validation_frame(st, idx, &caption);
        Ok(super::validation_text::validation_signal(
            &self.engine(),
            st,
            idx,
            msg,
            "",
            "TestValidation",
            frame,
        ))
    }

    /// The entry `typed` into a Code table field (position `pos` of the page's record) related to a table: a prefix of a key,
    /// case ignored, where no key is the text, takes the first such key in key order (:606, :1196;
    /// SetValueTableRelationMore.al:737, :755, :791, :837), also over a held value and on an OpenNew row. Measured on a Card over
    /// its source table opened on its own, the control the page's own with no extension trigger, related to the table or its
    /// key field, whose primary key is one Code field no longer than the field, with no CaptionML, in an English session.
    /// Everywhere else, and for an exact key or no key that starts with the text, the entry keeps main's path: it gives the
    /// "cannot be found" error and keeps the held value (:619, SetValueTableRelationMore.al:773, :853), and a where() relation
    /// applies its filter to the exact key (:1170, :1183).
    fn field_prefix_entry(
        &mut self,
        st: &St,
        idx: usize,
        pos: usize,
        typed: &str,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let own_control = c.owner.is_none() && c.ext_triggers.is_empty() && c.ext_replaced.is_empty();
        let page = self.is_card(st)
            && self.has_source(st)
            && !self.is_list(st)
            && !self.is_request_page(st)
            && st.borrow().host.is_none()
            && !self.shows_no_row(st, idx);
        let english = al_builtins::format::FormatCtx::language(self) == 1033;
        let Some(field) = self.control_field(st, idx) else {
            return Ok(());
        };
        let arm = match field.relation_arms.as_slice() {
            [arm] if arm.conditions.is_empty() && arm.wheres.as_deref() == Some(&[]) => arm.clone(),
            _ => return Ok(()),
        };
        let Ok(Value::Code(upper)) = ops::convert(Value::Text(typed.into()), &RtType::Code(None)) else {
            return Ok(());
        };
        let upper = upper.to_string();
        if !(own_control && page && english && field.relation_runtime.is_empty() && typed == typed.trim()) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let Some(object) = arm.table else {
            return Ok(());
        };
        let Some(related) = engine.tables[object].clone() else {
            return Ok(());
        };
        let key = match related.keys.first().map(Vec::as_slice) {
            Some([k]) if matches!(related.fields[*k].ty, RtType::Code(_)) => *k,
            _ => return Ok(()),
        };
        // The completed key must fit the field.
        let fits = match (&field.ty, &related.fields[key].ty) {
            (RtType::Code(Some(f)), RtType::Code(Some(k))) => f >= k && Value::text_len(typed) <= *k as usize,
            _ => false,
        };
        let checked = engine.field_facts[table.object as usize][pos].validate_relation;
        let temporary = engine.object_facts[object].temporary();
        let caption_ml = declares_caption_ml(&engine.program.objects[object].properties)
            || caption_ml_of_field(&engine, object, key);
        if !(fits && checked)
            || arm.field.is_some_and(|f| f != key)
            || temporary
            || caption_ml
            || related.fields[key].code_storage != CodeStorage::Text
        {
            return Ok(());
        }
        let exact = field_filter(key, FilterExpr::Eq(Value::Code(upper.clone().into())));
        if self.related_exists(Some(&rec), &related, &[exact])? {
            return Ok(());
        }
        let from = field_filter(key, FilterExpr::Range(Some(Value::Code(upper.clone().into())), None));
        let Some(found) = self
            .related_first(Some(&rec), &related, &[from])?
            .map(|row| key_text(&row[key]))
            .filter(|k| k.starts_with(&upper))
        else {
            return Ok(());
        };
        self.unseeded_read(&related, false, "the TableRelation completion of a TestPage entry")?;
        assume(Assumption::TestPageSetValueTableRelation);
        args[0] = Value::Code(found.into());
        Ok(())
    }
}

/// Whether `properties` declare a `CaptionML`.
fn declares_caption_ml(properties: &[(String, String)]) -> bool {
    properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("CaptionML"))
}

/// Whether field `pos` of table object `object` declares a `CaptionML`.
fn caption_ml_of_field(engine: &Engine, object: usize, pos: usize) -> bool {
    engine.program.objects[object]
        .table
        .as_ref()
        .and_then(|t| t.fields.get(pos))
        .is_some_and(|f| declares_caption_ml(&f.properties))
}

/// The text of a key value.
fn key_text(v: &Value) -> String {
    match v {
        Value::Text(t) | Value::Code(t) => t.to_string(),
        _ => String::new(),
    }
}

/// Whether a control's own TableRelation `text` is `Table` or `Table.Field`, with or without a `where(..)`, and names
/// exactly one table of the workspace, whose `TableType` is `Temporary`. A relation with an `if` condition does not.
fn relates_to_temporary_table(engine: &Engine, text: &str) -> bool {
    let Some((table, _)) = simple_relation(before_where(text)) else {
        return false;
    };
    matches!(tables_named(engine, &table).as_slice(), [t] if engine.object_facts[*t].temporary())
}

/// `text` up to its first `where` word outside double quotes (all of it when it has none).
fn before_where(text: &str) -> &str {
    let mut quoted = false;
    for (i, c) in text.char_indices() {
        if c == '"' {
            quoted = !quoted;
        } else if !quoted && text.get(i..i + 5).is_some_and(|w| w.eq_ignore_ascii_case("where")) {
            let starts_word = !text[..i].ends_with(|c: char| c.is_alphanumeric() || c == '_');
            let ends_word = !text[i + 5..].starts_with(|c: char| c.is_alphanumeric() || c == '_');
            if starts_word && ends_word {
                return &text[..i];
            }
        }
    }
    text
}

/// The field name and the constant of a `where(Field = const(x))` clause with one condition (`Field` bare or in double
/// quotes, `x` without quotes, parentheses or commas), if `wheres` is one.
fn one_const_where(wheres: &str) -> Option<(String, String)> {
    let word = |s: &str, w: &str| s.get(..w.len()).is_some_and(|h| h.eq_ignore_ascii_case(w));
    if !word(wheres, "where") {
        return None;
    }
    let inner = wheres[5..].trim().strip_prefix('(')?.strip_suffix(')')?.trim();
    let (name, rest) = match inner.strip_prefix('"') {
        Some(r) => r.split_once('"')?,
        None => inner.split_at(inner.find(|c: char| !(c.is_alphanumeric() || c == '_'))?),
    };
    let rest = rest.trim_start().strip_prefix('=')?.trim_start();
    if !word(rest, "const") {
        return None;
    }
    let constant = rest[5..].trim_start().strip_prefix('(')?.strip_suffix(')')?.trim();
    let plain = !constant.is_empty() && !constant.contains(['(', ')', '\'', '"', ',']);
    (!name.is_empty() && plain).then(|| (name.to_string(), constant.to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn one_const_where_reads_one_condition_only() {
        assert_eq!(
            one_const_where("where(Active = const(true))"),
            Some(("Active".into(), "true".into()))
        );
        assert_eq!(
            one_const_where("WHERE (\"Is Active\"=CONST(Yes))"),
            Some(("Is Active".into(), "Yes".into()))
        );
        assert_eq!(one_const_where("where(Active = filter(true))"), None);
        assert_eq!(one_const_where("where(Active = const(true), Name = const(A))"), None);
        assert_eq!(one_const_where("where(Name = const('A B'))"), None);
        assert_eq!(one_const_where("where(Code = field(Other))"), None);
    }
}
