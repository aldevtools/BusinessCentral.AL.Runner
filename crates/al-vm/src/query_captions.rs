//! The caption of a query column or filter() element, which `ColumnCaption` gives and `GetFilters` names a filter by.
//! Entry point: `column_caption`.
//!
//! A column takes its caption from a table field: the field it reads, or for a FlowField the field its CalcFormula reads.
//! What the pinned corpus does not cover yet is assumption `query-flowfield-column-name` (al-runner issue 7401).

use crate::Session;
use crate::hostvalues::{
    SYSTEM_CREATED_AT, SYSTEM_CREATED_BY, SYSTEM_ID, SYSTEM_MODIFIED_AT, SYSTEM_MODIFIED_BY, SYSTEM_ROW_VERSION,
};
use crate::platform::objects::ml_entry;
use crate::recmeta::string_literal;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::format::FormatCtx;
use al_builtins::native::{Signal, unsupported};
use al_data::TableDef;
use al_ir as ir;

/// The caption of the SystemRowVersion field in every measured language, and the name of a column over an Exist FlowField.
const TIMESTAMP: &str = "timestamp";

/// The language beside English in which captions of system fields and of CaptionML are measured.
const GERMAN: i32 = 1031;

impl Session {
    /// The caption of column `col`: its `Caption` property, its name when it has a `Method`, else the caption of its field.
    /// A column over a FlowField has none of its own: `flow_source_caption`.
    pub(crate) fn column_caption(&self, def: &ir::Query, col: usize) -> Result<String, Signal> {
        let c = &def.columns[col];
        let table = def.items[c.item].table;
        let read = |f: usize| self.engine.program.objects[table].table.as_ref()?.fields.get(f);
        if let Some(flow) = c.field.and_then(read).filter(|f| !f.stored) {
            // A Caption beside a Method does not count here, as it does for a column over a normal field.
            if c.method.is_some() && c.caption.is_none() {
                return Ok(c.name.clone());
            }
            assume(Assumption::QueryFlowFieldColumnName);
            return match (&c.method, &flow.calc) {
                (Some(_), _) => Ok(c.name.clone()),
                (None, Some(calc)) => self.flow_source_caption(c, calc),
                (None, None) => unsupported(format!("the caption of query column {} over a FlowField", c.name)),
            };
        }
        if let Some(caption) = &c.caption {
            return Ok(caption.clone());
        }
        // A totals column (Sum, Count, Average, Min, Max) without a Caption is captioned by its name
        // (corpus:"LT CF Query Leads"/TotalsColumns_NameAndCaption, corpus:"LT CF Query Leads"/CountColumn_RuntimeType; corpus:"LT Y78 Query Agg Outer"/Y78_Left_RuntimeFilterOnAggregates_A).
        if c.method.is_some() {
            return Ok(c.name.clone());
        }
        let Some(field) = c.field else {
            return unsupported("the caption of a Count column without a Caption property (not pinned)");
        };
        self.field_caption_of_column(c, table, field)
    }

    /// The caption of the field that the CalcFormula of a column's FlowField reads: the field it names, the first field of the
    /// counted table's primary key for a Count, `timestamp` for an Exist. The FlowField's own name and Caption, the column's
    /// Caption, the conditions and the place of the dataitem in the query do not count
    /// (corpus:"LT QOJ Outer Flow Below Join"/InnerThenLeftOuter_Columns_NameFilters,
    /// corpus:"LT QOJ Outer Flow Below Join"/InnerThenLeftOuter_Columns_CountAndExistFilters).
    fn flow_source_caption(&self, c: &ir::QueryColumn, calc: &ir::CalcFormula) -> Result<String, Signal> {
        let field = match calc.method {
            ir::CalcMethod::Exist => return Ok(TIMESTAMP.into()),
            ir::CalcMethod::Count => self.first_key_field(calc.table),
            _ => calc.field,
        };
        let Some(field) = field else {
            return unsupported(format!(
                "the caption of query column {} (its FlowField reads no field)",
                c.name
            ));
        };
        if let Some(what) = self.unmeasured_source(calc.table, field) {
            return unsupported(format!(
                "the caption of query column {} over a FlowField that reads {what}, in language {} (not pinned)",
                c.name,
                FormatCtx::language(self)
            ));
        }
        self.field_caption_of_column(c, calc.table, field)
    }

    /// What makes the caption of field `field` of table `table` in the language in force one that nobody measured: a system field
    /// outside English and German, or a CaptionML outside English without a German entry under 1031. A column over a normal
    /// field keeps the English caption there.
    fn unmeasured_source(&self, table: usize, field: usize) -> Option<&'static str> {
        let language = FormatCtx::language(self);
        let t = self.engine.tables[table].as_ref()?;
        if (SYSTEM_ID..SYSTEM_ROW_VERSION).contains(&t.fields[field].id) {
            return (![1033, GERMAN].contains(&language)).then_some("a system field");
        }
        let ml = self.caption_ml(t, field)?;
        (language != 1033 && german_entry(&ml, language).is_none()).then_some("a field with a CaptionML")
    }

    /// The CaptionML of a field without a Caption.
    fn caption_ml(&self, t: &TableDef, field: usize) -> Option<String> {
        match self.field_property(t, field, "Caption") {
            Some(_) => None,
            None => self.field_property(t, field, "CaptionML"),
        }
    }

    /// The first field of the primary key of table `table`. A table that declares no key has the field with the lowest number
    /// there, wherever the declaration has it (assumption `query-flowfield-column-name`).
    fn first_key_field(&self, table: usize) -> Option<usize> {
        let t = self.engine.tables[table].as_ref()?;
        let shape = self.engine.program.objects[table].table.as_ref()?;
        if shape.key_declared_in.first() != Some(&None) {
            return t.keys.first()?.first().copied();
        }
        (0..t.fields.len())
            .filter(|&pos| shape.fields[pos].stored && self.declaring_extension(t, pos).is_none())
            .min_by_key(|&pos| t.fields[pos].id)
    }

    /// The caption field `field` of table `table` gives a query column. It is the field's caption without its CaptionClass:
    /// no literal area and no expression counts here, unlike in `FieldCaption` (`field_caption_written`).
    fn field_caption_of_column(&self, c: &ir::QueryColumn, table: usize, field: usize) -> Result<String, Signal> {
        let t = self.engine.tables[table].clone().expect("table");
        if let Some(why) = self.field_caption_class_refusal(&t, field) {
            return unsupported(why);
        }
        if let Some(class) = self.field_property(&t, field, "CaptionClass") {
            if string_literal(&class).is_some_and(|text| !text.contains(',')) {
                return unsupported(format!(
                    "the caption of query column {} whose field's CaptionClass {class} has no comma (not pinned)",
                    c.name
                ));
            }
            assume(Assumption::QueryFlowFieldColumnName);
        }
        match self.field_caption_translation(&t, field, false) {
            Err(why) => return unsupported(why),
            Ok(Some(text)) => return Ok(text),
            Ok(None) => {}
        }
        let language = FormatCtx::language(self);
        if let Some(caption) = system_field_caption(&t, field, language) {
            assume(Assumption::QueryFlowFieldColumnName);
            return Ok(caption.into());
        }
        let entry = self.caption_ml(&t, field).and_then(|ml| german_entry(&ml, language));
        if let Some(text) = entry {
            assume(Assumption::QueryFlowFieldColumnName);
            return Ok(text);
        }
        Ok(self.field_caption(&t, field))
    }
}

/// The German entry of a CaptionML, when `language` is German: the one language beside English whose entry is measured.
/// `None` without one: no English entry in its place.
fn german_entry(ml: &str, language: i32) -> Option<String> {
    (language == GERMAN).then(|| ml_entry(ml, "DEU").ok()?).flatten()
}

/// The caption of a system field where it is not the English one the field declares: `timestamp` for SystemRowVersion in every
/// language, and the German captions.
fn system_field_caption(t: &TableDef, field: usize, language: i32) -> Option<&'static str> {
    match (t.fields[field].id, language) {
        (SYSTEM_ROW_VERSION, _) => Some(TIMESTAMP),
        (SYSTEM_ID, GERMAN) => Some("System-ID"),
        (SYSTEM_CREATED_AT, GERMAN) => Some("Erstellt am"),
        (SYSTEM_CREATED_BY, GERMAN) => Some("Erstellt von"),
        (SYSTEM_MODIFIED_AT, GERMAN) => Some("Geändert am"),
        (SYSTEM_MODIFIED_BY, GERMAN) => Some("Geändert von"),
        _ => None,
    }
}
