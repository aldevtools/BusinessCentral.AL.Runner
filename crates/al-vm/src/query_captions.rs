//! The caption of a query column or filter() element, which `ColumnCaption` gives and `GetFilters` names a filter by.
//! Entry point: `column_caption`.
//!
//! A column takes its caption from a table field: the field it reads, or for a FlowField the field its CalcFormula reads.
//! What the pinned corpus does not cover yet is assumption `query-flowfield-column-name` (al-runner issue 7401).

use crate::Session;
use crate::hostvalues::{SYSTEM_ID, SYSTEM_ROW_VERSION};
use crate::platform::language_codes;
use crate::recmeta::{WrittenCaption, string_literal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::format::ml_entries;
use al_builtins::native::{Signal, unsupported};
use al_data::TableDef;
use al_ir as ir;

/// The caption of the SystemRowVersion field in every measured language, and the name of a column over an Exist FlowField.
const TIMESTAMP: &str = "timestamp";

impl Session {
    /// The caption of column `col`: its `Caption` property, its name when it has a `Method`, else the caption of its field.
    /// A column over a FlowField has none of its own: `flow_source_caption`.
    pub(crate) fn column_caption(&self, def: &ir::Query, col: usize) -> Result<String, Signal> {
        let c = &def.columns[col];
        let table = def.items[c.item].table;
        let read = |f: usize| self.engine.program.objects[table].table.as_ref()?.fields.get(f);
        if let Some(flow) = c.field.and_then(read).filter(|f| !f.stored && !f.flow_filter) {
            // The name, as over a normal field (corpus-pr2809:"LT QOJ Outer Flow Below Join"/GetFilters_FlowField_MethodColumns).
            // A Caption beside the Method does not count, as it does there.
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
        self.normal_field_caption(c, table, field)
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
        let t = self.engine.tables[calc.table].clone().expect("table");
        self.caption_without_class(&t, field)
            .or_else(|why| unsupported(format!("the caption of query column {}: {why}", c.name)))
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

    /// The caption a column over normal field `field` of table `table` takes. Where `FieldCaption` has the same text, or this
    /// rule refuses, the column goes by that text as before; every other text is the assumption's.
    fn normal_field_caption(&self, c: &ir::QueryColumn, table: usize, field: usize) -> Result<String, Signal> {
        let t = self.engine.tables[table].clone().expect("table");
        let read = match self.field_caption_written(&t, field, false) {
            Ok(WrittenCaption::Text(text)) => Some(text),
            _ => None,
        };
        match (self.caption_without_class(&t, field), read) {
            (Ok(text), Some(read)) if text == read => Ok(text),
            (Err(_), Some(read)) => Ok(read),
            (Ok(text), _) => {
                assume(Assumption::QueryFlowFieldColumnName);
                Ok(text)
            }
            (Err(why), None) => unsupported(format!("the caption of query column {}: {why}", c.name)),
        }
    }

    /// The caption of field `field` of `t` in the language in force, as a query column takes it: no CaptionClass counts,
    /// unlike in `FieldCaption` (`field_caption_written`). `Err` says what nobody measured.
    fn caption_without_class(&self, t: &TableDef, field: usize) -> Result<String, String> {
        let f = &t.fields[field];
        if f.id >= SYSTEM_ID {
            let language = self.platform_text_language();
            return system_field_caption(f.id, language)
                .map(str::to_string)
                .ok_or_else(|| format!("system field {} in language {language} (not pinned)", f.name));
        }
        let shape = self.engine.program.objects[t.object as usize].table.as_ref();
        let declared = shape.and_then(|s| s.fields.get(field));
        let (captions, modified_by) = declared.map_or((Vec::new(), &[][..]), |d| {
            (declared_captions(&d.properties), &d.caption_modified_by[..])
        });
        let unmeasured =
            |what: &str| -> Result<String, String> { Err(format!("field {} {what} (not pinned)", f.name)) };
        if modified_by.len() > 1 {
            return unmeasured("whose caption more than one table extension sets");
        }
        let languages = self.caption_languages()?;
        if let Some(text) = self.column_caption_translation(t, field, languages)? {
            return Ok(text);
        }
        let entry = |code: &str| {
            captions
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(code))
                .map(|(_, text)| text.clone())
        };
        let ml = self.field_property(t, field, "CaptionML").is_some();
        // The merged table keeps the last CaptionML only: an entry it lacks can stand in the one it replaced.
        let replaced = !modified_by.is_empty() && ml && self.field_property(t, field, "Caption").is_none();
        for language in languages {
            let codes = language_codes(language);
            if let Some(text) = codes.into_iter().flatten().find_map(entry) {
                return Ok(text);
            }
            if replaced {
                return unmeasured(&format!(
                    "whose CaptionML a table extension sets without an entry for language {language}"
                ));
            }
            if ml && codes[1].is_none() {
                return unmeasured(&format!(
                    "with a CaptionML in language {language}, whose language code is unknown"
                ));
            }
        }
        Ok(entry("ENU").unwrap_or_else(|| f.name.clone()))
    }
}

/// The captions a field declares by language code. A Caption is the ENU entry; what a table extension sets comes later in
/// `properties` and replaces the entries of the same language only.
fn declared_captions(properties: &[(String, String)]) -> Vec<(String, String)> {
    let mut out: Vec<(String, String)> = Vec::new();
    for (name, value) in properties {
        let entries = match name.to_ascii_lowercase().as_str() {
            "caption" => string_literal(value)
                .map(|text| vec![("ENU".into(), text)])
                .unwrap_or_default(),
            "captionml" => ml_entries(value).unwrap_or_default(),
            _ => continue,
        };
        for (code, text) in entries {
            out.retain(|(k, _)| !k.eq_ignore_ascii_case(&code));
            out.push((code, text));
        }
    }
    out
}

/// The caption of system field `id`: `timestamp` for SystemRowVersion in every language, else the measured texts.
fn system_field_caption(id: u32, language: i32) -> Option<&'static str> {
    if id == SYSTEM_ROW_VERSION {
        return Some(TIMESTAMP);
    }
    // SystemId, SystemCreatedAt, SystemCreatedBy, SystemModifiedAt, SystemModifiedBy.
    let texts: [&str; 5] = match language {
        1033 | 2057 | 3081 | 4105 | 2068 | 1078 | 4103 | 5132 => {
            ["System ID", "Created At", "Created By", "Modified At", "Modified By"]
        }
        1031 | 2055 | 3079 => [
            "System-ID",
            "Erstellt am",
            "Erstellt von",
            "Geändert am",
            "Geändert von",
        ],
        1036 | 2060 => ["ID système", "Créé à", "Créé par", "Modifié à", "Modifié par"],
        3084 => ["Code système", "Créé à", "Créé par", "Modifié à", "Modifié par"],
        1030 => [
            "System-id",
            "Oprettet kl.",
            "Oprettet af",
            "Redigeret kl.",
            "Redigeret af",
        ],
        1034 | 2058 | 3082 => [
            "Id. de sistema",
            "Hora de creación",
            "Autor",
            "Hora de modificación",
            "Autor de la modificación",
        ],
        1035 => ["Järjestelmän tunnus", "Luotu", "Luonut", "Muokattu", "Muokannut"],
        1040 | 2064 => [
            "ID sistema",
            "Ora creazione",
            "Autore creazione",
            "Ora modifica",
            "Autore modifica",
        ],
        1043 | 2067 => [
            "Systeem-id",
            "Gemaakt om",
            "Gemaakt door",
            "Gewijzigd op",
            "Gewijzigd door",
        ],
        1044 => ["System-ID", "Opprettet", "Opprettet av", "Endret", "Endret av"],
        1053 => [
            "System-ID",
            "Skapades vid",
            "Skapades av",
            "Ändrades vid",
            "Ändrades av",
        ],
        1045 => [
            "Identyfikator systemu",
            "Utworzono o",
            "Utworzone przez",
            "Zmodyfikowano o",
            "Zmodyfikowane przez",
        ],
        1046 => [
            "ID do Sistema",
            "Criação em",
            "Criação de",
            "Modificação em",
            "Modificação de",
        ],
        2070 => [
            "ID do Sistema",
            "Criado Em",
            "Criado Por",
            "Modificado Em",
            "Modificado Por",
        ],
        1041 => ["システム ID", "作成日時", "作成者", "変更日時", "更新者"],
        1049 => [
            "ИД системы",
            "Когда создано",
            "Кем создано",
            "Когда изменено",
            "Кем изменено",
        ],
        1050 => [
            "ID sustava",
            "Izrađeno u",
            "Autor izrade",
            "Izmijenjeno na",
            "Autor izmjene",
        ],
        9242 => ["ID sistema", "Vreme kreiranja", "Autor", "Vreme izmene", "Autor izmene"],
        2052 => ["系统 ID", "创建时间", "创建者", "修改时间", "修改者"],
        1028 | 3076 => ["系統識別碼", "建立時間", "建立者", "修改時間", "修改者"],
        _ => return None,
    };
    texts.get((id - SYSTEM_ID) as usize).copied()
}
