//! The caption of a query column or filter() element, which `ColumnCaption` gives and `GetFilters` names a filter by.
//! Entry point: `column_caption`.
//!
//! A column takes its caption from a table field: the field it reads, or for a FlowField the field its CalcFormula reads.
//! What the pinned corpus does not cover yet is assumption `query-flowfield-column-name` (al-runner issue 7401).

use crate::Session;
use crate::hostvalues::{SYSTEM_ID, SYSTEM_ROW_VERSION};
use crate::platform::language_names;
use crate::recmeta::{WrittenCaption, string_literal};
use al_builtins::assumptions::{Assumption, add_hit_bits, assume, with_marks_apart};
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
    /// rule refuses, the column goes by that text as before, with its marks alone; every other text is the assumption's.
    fn normal_field_caption(&self, c: &ir::QueryColumn, table: usize, field: usize) -> Result<String, Signal> {
        let t = self.engine.tables[table].clone().expect("table");
        let read = match self.field_caption_written(&t, field, false) {
            Ok(WrittenCaption::Text(text)) => Some(text),
            _ => None,
        };
        let (rule, marks) = with_marks_apart(|| self.caption_without_class(&t, field));
        match (rule, read) {
            (Ok(text), Some(read)) if text == read => Ok(text),
            (Err(_), Some(read)) => Ok(read),
            (Ok(text), _) => {
                add_hit_bits(marks);
                assume(Assumption::QueryFlowFieldColumnName);
                Ok(text)
            }
            (Err(why), None) => unsupported(format!("the caption of query column {}: {why}", c.name)),
        }
    }

    /// The caption of field `field` of `t` in the language in force, as a query column takes it: no CaptionClass counts,
    /// unlike in `FieldCaption` (`field_caption_written`). `Err` says what nobody measured. Each language is searched on its own,
    /// by its own code and culture and then by those of its primary language; English is the last one
    /// (corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_CaptionMLEntries,
    /// corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_CulturesOfTranslationFiles).
    fn caption_without_class(&self, t: &TableDef, field: usize) -> Result<String, String> {
        let f = &t.fields[field];
        if f.id >= SYSTEM_ID {
            let Some(language) = self.platform_text_language() else {
                return Err(format!("system field {} in a background session (not pinned)", f.name));
            };
            return system_field_caption(f.id, language)
                .map(str::to_string)
                .ok_or_else(|| format!("system field {} in language {language} (not pinned)", f.name));
        }
        let sources = self.caption_sources(t, field)?;
        for language in self.caption_languages()? {
            let [own, primary] = language_names(language);
            for (code, culture) in [own, primary].into_iter().flatten() {
                if let Some(text) = self.caption_entry(&sources, code, culture)? {
                    return Ok(text);
                }
            }
            let names_primary = |s: &CaptionSource| s.ml || self.app_translates(s.app, language);
            if primary.is_none() && sources.iter().any(names_primary) {
                return Err(format!(
                    "field {} in language {language}, whose primary language is unknown (not pinned)",
                    f.name
                ));
            }
        }
        let english = self.caption_entry(&sources, "ENU", "en-US")?;
        Ok(english.unwrap_or_else(|| f.name.clone()))
    }

    /// The text a saved dataset in `language` shows, whatever kind of text it is: the first of `sources` that has one for the
    /// language's culture, else for its primary language's (de-AT takes de-DE), else for en-US, also under en-US
    /// (assumption `report-language-every-start`). `None`: the text as declared.
    fn dataset_source_text(&self, sources: &[CaptionSource], language: i32) -> Result<Option<String>, String> {
        let cultures = language_names(language).into_iter().flatten();
        for (code, culture) in cultures.chain([("ENU", "en-US")]) {
            if let Some(text) = self.caption_entry(sources, code, culture)? {
                return Ok(Some(text));
            }
        }
        Ok(None)
    }

    /// The caption of field `field` of `t` in a saved dataset in `language`.
    pub(crate) fn dataset_field_text(&self, t: &TableDef, field: usize, language: i32) -> Result<String, String> {
        let text = self.dataset_source_text(&self.caption_sources(t, field)?, language)?;
        Ok(text.unwrap_or_else(|| t.fields[field].name.clone()))
    }

    /// The text `source`, which app `app` declares under translation unit `unit`, in a saved dataset in `language`.
    pub(crate) fn dataset_unit_text(
        &self,
        app: usize,
        unit: String,
        source: &str,
        language: i32,
    ) -> Result<String, String> {
        let declared = CaptionSource {
            app,
            unit,
            ml: false,
            entries: vec![("ENU".into(), source.to_string())],
        };
        let text = self.dataset_source_text(&[declared], language)?;
        Ok(text.unwrap_or_else(|| source.to_string()))
    }

    /// Whether a CaptionML of field `field` of `t` has an entry for `language` itself, not for its primary language.
    pub(crate) fn caption_ml_names(&self, t: &TableDef, field: usize, language: i32) -> Result<bool, String> {
        let [own, _] = language_names(language);
        let sources = self.caption_sources(t, field)?;
        Ok(own.is_some_and(|(code, _)| sources.iter().any(|s| s.ml && s.entry(code).is_some())))
    }

    /// The objects that say something about the caption of field `field` of `t`, the one that counts most first: the table
    /// extensions that set it, last applied first ([`Session::table_extensions_in_order`]), then the declaration
    /// (corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_SeveralExtensions,
    /// corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_ExtensionsOfSeveralApps).
    fn caption_sources(&self, t: &TableDef, field: usize) -> Result<Vec<CaptionSource>, String> {
        let objects = &self.engine.program.objects;
        let table = &objects[t.object as usize];
        let Some(declared) = table.table.as_ref().and_then(|s| s.fields.get(field)) else {
            return Ok(Vec::new());
        };
        let source = |object: u32, properties: &[(String, String)], kind: &str| {
            let (app, unit) = self.caption_unit(t, field, object, kind);
            Ok(CaptionSource {
                app,
                unit,
                ml: properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("CaptionML")),
                entries: declared_captions(properties)?,
            })
        };
        let Some((declaration, modified)) = declared.caption_set_by.split_first() else {
            let object = declared.declared_in.unwrap_or(t.object);
            return Ok(vec![source(object, &declared.properties, "Field")?]);
        };
        let by: Vec<usize> = modified.iter().map(|m| m.object as usize).collect();
        let order = self.table_extensions_in_order(t.object as usize, &by);
        let mut modified: Vec<_> = modified.iter().collect();
        modified.sort_by_key(|m| std::cmp::Reverse(order.iter().position(|&e| e == m.object as usize)));
        modified
            .into_iter()
            .map(|m| source(m.object, &m.properties, "Change"))
            .chain([source(declaration.object, &declaration.properties, "Field")])
            .collect()
    }

    /// The text the first of `sources` gives for the language of `code` and `culture`: its entry, or the unit of its app's file
    /// for that culture. Beside a CaptionML the unit does not count
    /// (corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_TranslationUnits), but it is looked up too: a file that
    /// `culture_unit` refuses may give one that does.
    fn caption_entry(&self, sources: &[CaptionSource], code: &str, culture: &str) -> Result<Option<String>, String> {
        for source in sources {
            let unit = self.culture_unit(source.app, &source.unit, culture, source.entry("ENU"))?;
            if let Some(text) = unit.filter(|_| !source.ml) {
                return Ok(Some(text));
            }
            if let Some(text) = source.entry(code) {
                return Ok(Some(text.to_string()));
            }
        }
        Ok(None)
    }
}

/// What one object says about the caption of a field.
struct CaptionSource {
    /// Its app, whose translation files may hold `unit`.
    app: usize,
    unit: String,
    /// It has a CaptionML.
    ml: bool,
    /// Its captions by language code ([`declared_captions`]).
    entries: Vec<(String, String)>,
}

impl CaptionSource {
    fn entry(&self, code: &str) -> Option<&str> {
        let entry = self.entries.iter().find(|(k, _)| k.eq_ignore_ascii_case(code));
        entry.map(|(_, text)| text.as_str())
    }
}

/// The captions that `properties` of one object state, by language code. A Caption is the ENU entry. `Err`: a property that
/// cannot be read.
fn declared_captions(properties: &[(String, String)]) -> Result<Vec<(String, String)>, String> {
    let mut out: Vec<(String, String)> = Vec::new();
    for (name, value) in properties {
        let entries = match name.to_ascii_lowercase().as_str() {
            "caption" => string_literal(value)
                .map(|text| vec![("ENU".into(), text)])
                .ok_or_else(|| format!("the Caption {value} (not a text)"))?,
            "captionml" => ml_entries(value)?,
            _ => continue,
        };
        out.extend(entries);
    }
    Ok(out)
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
