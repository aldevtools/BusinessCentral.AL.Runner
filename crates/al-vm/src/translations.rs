//! Reads of a text a translation file could change (ADR-053 step 1, al-runner issue 5772).
//!
//! An app that ships a translation file (`Translations/*.xlf`, not the generated `*.g.xlf`; `al_ir::AppInfo::translations`)
//! has its labels, captions, option captions and enum value captions translated by BC in the session's language: after
//! `GlobalLanguage(2067)` real BC 28.1 answers `Vrijgegeven` for `Format` of an enum value with `Caption = 'Released'`,
//! accepts it in `Evaluate`, and answers `Hallo wereld` for `Label 'Hello world'` (issue 5772, three tests that pass on
//! BC). The runtime does not apply translations, so in a language other than 1033 such a read is refused instead of
//! answering the source text. Which file applies (exact culture, a fallback, an `en-US` file under 1033) is not pinned
//! (ADR-053 probes P1 to P4), so a translation file of the language in force refuses, whatever its culture; files of other
//! languages only keep the source texts (`translates_into`).
//!
//! An app without a translation file keeps the source text in every language, as the corpus pins under 1031 for its own
//! apps, which ship none (corpus:"LT EFCap Filter", corpus:"LT AA Field Tests").

use super::*;

mod class_field;

/// Whether app `a` may translate a text in `language`: it ships a translation file of that language (any culture), or one
/// whose language is not known (a package, whose files are not read; a file that could not be read; a language without a
/// known culture). An app whose files are all of other languages keeps its source texts, as an app without a file does:
/// corpus:"LT TA Xliff Tests"/TA_Captions_Language_Without_File (nl-NL file, 1031: field caption, table
/// caption and option caption keep the source) and the corpus cases that read captions, CaptionML, option captions and
/// control captions under 1031 in the corpus app that ships the nl-NL file (for example misc/lt-probes-needed-5/
/// corpus:"LT PnE Format Option" OptionField_CaptionDiffersFromMember_German, corpus:"LT AP TestPage Tests" Ap17_NotBlank_List).
fn translates_into(a: &al_ir::AppInfo, language: i32) -> bool {
    if !a.translations {
        return false;
    }
    let heads = a.translation_heads();
    if heads.is_empty() {
        return true;
    }
    let Some(culture) = crate::platform::culture_name(language) else {
        return true;
    };
    heads
        .iter()
        .any(|f| f.error.is_some() || family(&f.target_language) == family(culture))
}

/// The cultures whose file is pinned to give the units of another culture of its language that has no file of its own: the
/// nl-NL file under nl-BE (corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate, corpus:"LT TA Xliff Tests"/TA_Label_Text). Other languages wait for corpus probe
/// TlTranslationCells.al (fr-FR under fr-BE, fr-CA and fr-CH; en-GB under en-AU) and stay refused.
const PINNED_FALLBACKS: &[&str] = &["nl-NL"];
/// The culture whose file serves a field's caption or a Label under de-CH and de-AT (assumption `caption-class-field-language`).
const GERMAN_FALLBACK: &[&str] = &["de-DE"];

/// The language of culture `c` (`nl` for `nl-BE`), lowercase.
fn family(c: &str) -> String {
    c.split('-').next().unwrap_or(c).to_ascii_lowercase()
}

/// The extension objects (table, page, enum extensions) that extend `base`.
fn extensions_of<'a>(p: &'a al_ir::Program, base: &'a al_ir::Object) -> impl Iterator<Item = &'a al_ir::Object> {
    p.objects
        .iter()
        .filter(|o| o.kind.extended() == Some(base.kind) && o.extends_id == base.id)
}

/// Every translation file of app `a` with its units (a package's are read here).
fn read_files(a: &al_ir::AppInfo) -> impl Iterator<Item = &al_ir::TranslationFile> {
    (0..a.translation_heads().len()).map(|i| a.translation_file(i))
}

/// A table whose caption the language gate refuses, in a shape `Format` of its RecordId was measured for
/// (`Session::record_id_caption_shape`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RecordIdCaptionShape {
    /// A table in a namespace whose own app ships no translation file of the language in force; an app that ships one extends
    /// it (Item and Sales Invoice Header in corpus:"LT R7184 Base App Caption").
    ExtendedByTranslatingApp,
    /// A table whose own app ships a translation file of the language in force: outside any namespace with no extension
    /// (LT TA Item), or extended only by that app's extensions, none declaring a caption (BC 28.5, W1, a de-DE file under
    /// GlobalLanguage 1031, probe `Table Caption Own Probe`: one and two extensions, a namespace table).
    OwnAppTranslates,
}

/// The table extensions of a table in the measured extension sets: none, only extensions of the owning app, or at least
/// one extension of another app (with or without extensions of the owning app; BC 27.6, GlobalLanguage 1031, probe
/// `Table Caption Own Probe` T20-T23 and T27-T44).
#[derive(Clone, Copy, PartialEq, Eq)]
enum ExtensionSet {
    None,
    OwnAppOnly,
    ForeignOrMixed,
}

/// The reader of a table caption. Only the readers a probe measured get the own-app extension shape; every other reader
/// keeps the step 1 refusal.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CaptionReader {
    /// `TableCaption` of a Record (measured: T01, T03, T05, T07).
    TableCaption,
    /// `RecordRef.Caption` (measured: T02, T04, T06, T08).
    RecordRefCaption,
    /// A reader no probe measured for this shape, or one the runner cannot write (an error text: BC writes the whole
    /// sentence in the session's language): it keeps the step 1 refusal.
    Other,
}

impl CaptionReader {
    /// Whether the reader is one both extension probes measured, for extensions of the owning app and of other apps
    /// (TableCaption, RecordRef.Caption); `Other` keeps the step 1 refusal.
    pub(crate) fn serves_extensions(self) -> bool {
        matches!(self, CaptionReader::TableCaption | CaptionReader::RecordRefCaption)
    }
}

impl Session {
    /// The extension set of table `object`: the one function that decides whether every extension belongs to the table's
    /// own app, for the gate ([`Self::own_app_extension_only`]) and the assumption flag ([`Self::table_caption_translation`]).
    fn extension_set(&self, object: usize) -> ExtensionSet {
        let p = &self.engine.program;
        let Some(o) = p.objects.get(object) else {
            return ExtensionSet::None;
        };
        let mut own = false;
        let mut foreign = false;
        for e in extensions_of(p, o) {
            if e.app == o.app {
                own = true;
            } else {
                foreign = true;
            }
        }
        match (own, foreign) {
            (false, false) => ExtensionSet::None,
            (true, false) => ExtensionSet::OwnAppOnly,
            _ => ExtensionSet::ForeignOrMixed,
        }
    }

    /// Whether every extension of table `object` belongs to the table's own app and none declares a `Caption` or
    /// `CaptionML`: the shape whose caption read takes the owning app's unit (BC 27.6, GlobalLanguage 1031, probe
    /// `Table Caption Own Probe` codeunit 51870: one extension with and without a field, two and three extensions, and a
    /// namespace table, read by `TableCaption` and `RecordRef.Caption`). A table no extension extends: `false`.
    pub(crate) fn own_app_extension_only(&self, object: usize) -> bool {
        if self.extension_set(object) != ExtensionSet::OwnAppOnly {
            return false;
        }
        let Some(o) = self.engine.program.objects.get(object) else {
            return false;
        };
        !extensions_of(&self.engine.program, o).any(extension_declares_caption)
    }

    /// Whether the app of object `object` may translate its texts in `language` (`translates_into`): it ships a translation
    /// file of that language, or one whose language is not known.
    pub(crate) fn app_translates_into(&self, object: usize, language: i32) -> bool {
        let p = &self.engine.program;
        p.objects
            .get(object)
            .and_then(|o| p.apps.get(o.app as usize))
            .is_none_or(|a| translates_into(a, language))
    }

    /// Why a read of a translatable text of object `object` (a table, field, enum value, page or control caption, an
    /// OptionCaption) is refused: the language in force is not 1033 and the object's app, or the app of an extension of
    /// it, ships a translation file. `what` names the text read.
    pub(crate) fn translated_read_refusal(&self, object: usize, what: impl FnOnce() -> String) -> Option<String> {
        let language = al_builtins::format::FormatCtx::language(self);
        if language == 1033 {
            return None;
        }
        let p = &self.engine.program;
        if !p.apps.iter().any(|a| translates_into(a, language)) {
            return None;
        }
        let translated = |o: &al_ir::Object| p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language));
        let base = p.objects.get(object)?;
        let hit = translated(base) || (base.id.is_some() && extensions_of(p, base).any(translated));
        hit.then(|| refusal(&what(), language))
    }

    /// The measured shape of the table with object index `object` whose caption [`Self::translated_read_refusal`] refuses, for
    /// `Format` of a RecordId; `None` for any other table. Both shapes are a table that declares its own `Caption` and no
    /// `CaptionML`, of which no table extension declares a Caption or CaptionML, measured
    /// under 1043 in corpus:"LT R7184 Base App Caption": the extended tables there are in a
    /// namespace (Item, Sales Invoice Header), the corpus app's own table is not (LT TA Item).
    fn record_id_caption_shape(&self, object: usize) -> Option<RecordIdCaptionShape> {
        let p = &self.engine.program;
        let o = p.objects.get(object)?;
        let declares = |k: &str| o.properties.iter().any(|(p, _)| p.eq_ignore_ascii_case(k));
        let flagged = o
            .properties
            .iter()
            .any(|(k, _)| k == al_ir::CAPTION_REFUSED || k == al_ir::EXT_CAPTION_OVER_OWN);
        // Lowering merges a table extension's Caption into the table's own list, so the Caption must not come from one.
        // Extension objects keep their own properties.
        let extension_captions = o.id.is_some()
            && p.objects.iter().any(|e| {
                e.kind.extended() == Some(al_ir::ObjKind::Table)
                    && e.extends_id == o.id
                    && extension_declares_caption(e)
            });
        if o.kind != al_ir::ObjKind::Table
            || !declares("Caption")
            || declares("CaptionML")
            || flagged
            || extension_captions
            || self.translated_read_refusal(object, String::new).is_none()
        {
            return None;
        }
        let language = al_builtins::format::FormatCtx::language(self);
        if !p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language)) {
            // The gate refuses only because an app that ships a file of the language extends the table.
            return o
                .namespace
                .is_some()
                .then_some(RecordIdCaptionShape::ExtendedByTranslatingApp);
        }
        (self.own_app_extension_only(object) || (o.namespace.is_none() && !self.extended(object)))
            .then_some(RecordIdCaptionShape::OwnAppTranslates)
    }

    /// Whether `Format(RecordId, 0, 9)` of the table with object index `object` runs although [`Self::translated_read_refusal`]
    /// refuses the table's caption. Format 9 names the table and never shows its caption (al-runner issue 8123): only for
    /// [`RecordIdCaptionShape::ExtendedByTranslatingApp`], the shape localization/app-xliff/lt-r7144-ext-caption/
    /// corpus:"LT R7184 Base App Caption"/R8123_RecordIdFormat9_ExtendedBaseAppTables_Dutch_EnglishText measures (Item and Sales Invoice Header, without and with a cross-app unit for
    /// the table caption, under 1043). Any other refused caption keeps format 9 refused.
    pub(crate) fn record_id_name_measured(&self, object: usize) -> bool {
        self.record_id_caption_shape(object) == Some(RecordIdCaptionShape::ExtendedByTranslatingApp)
    }

    /// The caption `Format(RecordId, 0, 1)` names table `t` by: the caption as its source declares it, which no translation
    /// file changes (`TableCaption` reads the unit, `Self::caption_checked`). `None` where the format is refused. Where the
    /// language gate refuses the caption, only in the measured shapes ([`Self::record_id_caption_shape`]; al-runner issue
    /// 8135): localization/app-xliff/lt-r7144-ext-caption/R7184BaseAppCaption.al:305-336 R8123_RecordIdFormat1_Dutch_SourceCaptions,
    /// `LT TA Item: R8123` for the corpus app's own table whose unit gives `TableCaption` `LT TA Artikel`, and `Item: R8123` and
    /// `Sales Invoice Header: R8123` for the tables an extension of another app extends. A table only its own app extends
    /// names the source caption too (BC 28.5, W1, probe `Table Caption Own Probe`; flagged
    /// `xliff-own-app-extension-caption` until corpus PR 2203 pins it). Any other refused caption, and an own table whose file could not be read for the
    /// language, keeps format 1 refused.
    pub(crate) fn record_id_caption(&self, t: &al_data::TableDef) -> Option<String> {
        let object = t.object as usize;
        let Some(why) = self.caption_refused(object) else {
            return Some(self.caption(t));
        };
        match (
            self.table_caption_translation(object, why, self.own_app_extension_only(object), false),
            self.record_id_caption_shape(object),
        ) {
            // No unit for the caption: the source caption, as `TableCaption` gives it.
            (Ok(None), _) => Some(self.source_caption(t)),
            // The assumption comes back only for a table an extension extends.
            (Ok(Some((_, assumption))), Some(RecordIdCaptionShape::OwnAppTranslates)) => {
                if let Some(assumption) = assumption {
                    al_builtins::assumptions::assume(assumption);
                }
                Some(self.source_caption(t))
            }
            (Err(_), Some(RecordIdCaptionShape::ExtendedByTranslatingApp)) => Some(self.source_caption(t)),
            _ => None,
        }
    }

    /// The refusal of a read of the caption of field `pos` of table `t` that declares a `Caption` or `CaptionML`.
    pub(crate) fn field_caption_translated(&self, t: &al_data::TableDef, pos: usize) -> Option<String> {
        if al_builtins::format::FormatCtx::language(self) == 1033
            || (self.field_property(t, pos, "Caption").is_none() && self.field_property(t, pos, "CaptionML").is_none())
        {
            return None;
        }
        self.translated_read_refusal(t.object as usize, || {
            format!("the caption of field {} of table {}", t.fields[pos].name, t.name)
        })
    }

    /// [`Self::translated_read_refusal`] for a text of the app with id `app` (a Label of its code), as a signal.
    pub(crate) fn translated_app_read(&self, app: &str, what: &str) -> Result<(), Signal> {
        let language = al_builtins::format::FormatCtx::language(self);
        if language == 1033 {
            return Ok(());
        }
        let shipped = self
            .engine
            .program
            .apps
            .iter()
            .any(|a| translates_into(a, language) && a.id.eq_ignore_ascii_case(app));
        if shipped {
            return Err(Signal::unsupported(refusal(what, language)));
        }
        Ok(())
    }

    /// The refusal of a read of the captions of enum `id` (`ordinal`: of that value only; `None`: of any value), when the
    /// enum declares a caption the read can see.
    pub(crate) fn enum_caption_refusal(&self, id: u32, ordinal: Option<i32>) -> Option<String> {
        let o = self.engine.program.objects.get(id as usize)?;
        let captioned = o
            .enum_captions
            .iter()
            .any(|(v, c)| !c.is_empty() && ordinal.is_none_or(|w| w == *v));
        if !captioned {
            return None;
        }
        self.translated_read_refusal(id as usize, || match ordinal {
            Some(w) => {
                let name = o
                    .enum_values
                    .iter()
                    .find(|(v, _)| *v == w)
                    .map_or_else(|| w.to_string(), |(_, n)| n.clone());
                format!("the caption of value {name} of enum {}", o.name)
            }
            None => format!("the captions of enum {}", o.name),
        })
    }
}

/// ADR-053 step 2: the translation files of an app folder are applied.
impl Session {
    /// The text of XLIFF unit `xliff` of app `app` in the language in force: `Ok(None)` keeps the source text, `Ok(Some)` is
    /// the unit's target, `Err` the reason the read is refused. In 1033, or for an app that ships no translation file, the
    /// source text stays (as in step 1). Otherwise the app's file for exactly the language's culture gives the target, and a
    /// unit without one gives the source; a language with no file of its own language keeps the source too
    /// (corpus:"LT TA Xliff Tests": TA_Enum_Format_And_Evaluate, TA_Label_Text and TA_Captions_And_Options under
    /// 1043, TA_Captions_Language_Without_File under 1031; al-runner issue 5772). With no file of the culture and exactly one
    /// of the same language for another culture that has the unit, that file gives the target where it is pinned
    /// ([`PINNED_FALLBACKS`]: the nl-NL file under 2067). The files come from an app folder or, read on the first ask, from a package (`al_ir::AppInfo::translation_heads`).
    /// Refused: an app whose files cannot be listed (a wrapper package); two files for one culture; a file that could not be
    /// read; a unit only another culture's file has while the culture's own file exists, or that several files of other
    /// cultures have (which one BC uses is not pinned: corpus probe TlTranslationCells.al, ADR-053 P3). A unit's state is
    /// read by [`unit_text`].
    pub(crate) fn app_translation(
        &self,
        app: usize,
        xliff: &str,
        what: &dyn Fn() -> String,
    ) -> Result<Option<String>, String> {
        self.app_translation_from(app, xliff, what, PINNED_FALLBACKS)
    }

    /// [`Self::app_translation`] of a field's caption or a Label: the de-DE file also serves de-CH and de-AT (assumption
    /// `caption-class-field-language`).
    fn german_sibling_unit_text(
        &self,
        app: usize,
        xliff: &str,
        what: &dyn Fn() -> String,
    ) -> Result<Option<String>, String> {
        let main = self.app_translation(app, xliff, what);
        let language = al_builtins::format::FormatCtx::language(self);
        if main.is_ok() || !matches!(crate::platform::culture_name(language), Some("de-CH" | "de-AT")) {
            return main;
        }
        let served = self.app_translation_from(app, xliff, what, GERMAN_FALLBACK)?;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassFieldLanguage);
        Ok(served)
    }

    fn app_translation_from(
        &self,
        app: usize,
        xliff: &str,
        what: &dyn Fn() -> String,
        fallbacks: &[&str],
    ) -> Result<Option<String>, String> {
        let language = al_builtins::format::FormatCtx::language(self);
        if language == 1033 {
            return Ok(None);
        }
        let Some(a) = self.engine.program.apps.get(app) else {
            return Ok(None);
        };
        if !a.translations {
            return Ok(None);
        }
        let refuse = |why: &str| {
            Err(format!(
                "translations are not supported: {} under GlobalLanguage {language} ({why})",
                what()
            ))
        };
        let heads = a.translation_heads();
        if heads.is_empty() {
            return refuse("the app ships a translation file");
        }
        let Some(culture) = crate::platform::culture_name(language) else {
            return refuse("the language's culture is not known");
        };
        let pick = |own: bool| -> Vec<usize> {
            (0..heads.len())
                .filter(|&i| {
                    let f = &heads[i];
                    if own {
                        f.error.is_some() || f.target_language.eq_ignore_ascii_case(culture)
                    } else {
                        f.error.is_none()
                            && !f.target_language.eq_ignore_ascii_case(culture)
                            && family(&f.target_language) == family(culture)
                    }
                })
                .collect()
        };
        let (own, others) = (pick(true), pick(false));
        // A file of the same language for another culture matters only when it has the unit: without one the source text
        // stays whichever file BC picks (corpus:"LT EL Evaluate Language" EL_Enum_NLB_2067: the enum has no unit in the
        // app's nl-NL file; read under nl-BE).
        let mut others_with_unit = Vec::new();
        let mut fallback = true;
        for &i in &others {
            let f = a.translation_file(i);
            if let Some(e) = &f.error {
                return refuse(&format!("the translation file {} could not be read: {e}", f.name));
            }
            if let Some(unit) = f.unit(xliff) {
                others_with_unit.push(unit);
                fallback &= fallbacks.iter().any(|c| c.eq_ignore_ascii_case(&f.target_language));
            }
        }
        match (own.as_slice(), others_with_unit.as_slice()) {
            ([_, _, ..], _) => refuse(&format!(
                "two translation files for {culture}, or one that could not be read"
            )),
            ([i], others) => {
                let file = a.translation_file(*i);
                if let Some(e) = &file.error {
                    return refuse(&format!("the translation file {} could not be read: {e}", file.name));
                }
                let unit = file.unit(xliff);
                if !others.is_empty() {
                    // The culture's own file decides whether or not it has the unit; without one the source text stays
                    // (assumption `xliff-exact-culture-over-sibling`, as the runtime did before).
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::XliffExactCultureOverSibling,
                    );
                }
                unit_text(unit)
            }
            ([], []) => Ok(None),
            ([], [unit]) if fallback => unit_text(Some(*unit)),
            ([], _) => refuse(&format!(
                "the app ships a translation file of the same language for another culture than {culture} with this unit"
            )),
        }
    }

    /// Whether an extension of object `object` exists: the texts it adds or changes (`modify`) are the extension's units, or
    /// texts of an app with no file, which are not looked up; such reads keep the step 1 refusal.
    pub(crate) fn page_extended(&self, object: usize) -> bool {
        self.extended(object)
    }

    pub(crate) fn extended(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let Some(base) = p.objects.get(object) else {
            return false;
        };
        base.id.is_some() && extensions_of(p, base).next().is_some()
    }

    /// The caption of value `ordinal` of enum `id` in the language in force, when a translation file can give it: `Ok(None)`
    /// for the source caption. A value without a declared caption, an extended enum outside [`Self::extended_enum_unit`], or
    /// an enum with no XLIFF name keeps the step 1 refusal.
    pub(crate) fn enum_caption_translated(&self, id: u32, ordinal: i32) -> Result<Option<String>, String> {
        let Some(why) = self.enum_caption_refusal(id, Some(ordinal)) else {
            return Ok(None);
        };
        let o = &self.engine.program.objects[id as usize];
        let Some(name) = o
            .enum_values
            .iter()
            .find(|(v, _)| *v == ordinal)
            .map(|(_, n)| n.clone())
        else {
            return Err(why);
        };
        if o.kind == al_ir::ObjKind::Enum && self.only_foreign_translating_extensions_enum(id as usize) {
            return Ok(None);
        }
        if o.kind != al_ir::ObjKind::Enum {
            return Err(why);
        }
        let (app, xliff) = if self.extended(id as usize) {
            self.extended_enum_unit(o, ordinal, &name).ok_or(why)?
        } else {
            (o.app as usize, enum_value_unit("Enum", &o.name, &name))
        };
        self.app_translation(app, &xliff, &|| {
            format!("the caption of value {name} of enum {}", o.name)
        })
    }

    /// The app and XLIFF unit that give the caption of value `name` (`ordinal`) of enum `o`, which enum extensions extend:
    /// a value the enum declares reads the enum's own app's unit, a value an extension in a second app adds reads that
    /// app's `EnumExtension` unit (corpus:"RX Xl Status Ext Tests"/Format_Dutch, corpus:"RX Xl Status Ext Tests"/Format_Belgian for Format under 1043 and
    /// 2067, corpus:"RX Xl Status Ext Tests"/Evaluate_Dutch for Evaluate). Measured with the enum's app shipping a translation file of the language in force and
    /// the extension app's file holding only its own unit; an extension app with no file keeps its values' source captions
    /// as any app without a file does (ADR-053 step 1, `translates_into`). A value an extension in the enum's own app adds
    /// reads the merged unit `Enum <enum> - EnumValue <value>` of that app, never its `EnumExtension` unit; an enum with a
    /// same-app extension runs through the assumption `xliff-enum-ext-same-app-merged-unit`. `None` keeps the step 1
    /// refusal: an enum app that does not translate into the language (`only_foreign_translating_extensions_enum` decides
    /// those), an extension app in a second app whose files cannot be listed or read, and one whose file has a unit of the
    /// extended enum itself (not measured).
    fn extended_enum_unit(&self, o: &al_ir::Object, ordinal: i32, name: &str) -> Option<(usize, String)> {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        if !p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language)) {
            return None;
        }
        let enum_units = format!("{} - ", al_ir::xliff_part("Enum", &o.name));
        let same_app = |e: &al_ir::Object| e.app == o.app;
        let extensions: Vec<&al_ir::Object> = extensions_of(p, o).collect();
        let measured = extensions.iter().all(|e| {
            same_app(e)
                || p.apps.get(e.app as usize).is_some_and(|a| {
                    !translates_into(a, language)
                        || (!a.translation_heads().is_empty()
                            && a.translation_heads().iter().all(|f| f.error.is_none())
                            && !read_files(a).any(|f| f.units.iter().any(|(k, _)| k.starts_with(&enum_units))))
                })
        });
        if !measured {
            return None;
        }
        if extensions.iter().any(|e| same_app(e)) {
            // corpus PR 1929, localization/app-xliff/enum-ext-same-app/EnumExtSameApp.al:214-:269 (Format), :298-:398
            // (Evaluate), majors 27, 28 and 29.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffEnumExtSameAppMergedUnit);
        }
        Some(
            match extensions
                .iter()
                .find(|e| e.enum_values.iter().any(|(v, _)| *v == ordinal))
            {
                Some(e) if same_app(e) => (o.app as usize, enum_value_unit("Enum", &o.name, name)),
                Some(e) => (e.app as usize, enum_value_unit("EnumExtension", &e.name, name)),
                None => (o.app as usize, enum_value_unit("Enum", &o.name, name)),
            },
        )
    }

    /// Every caption of enum `id` in the language in force, for Evaluate: `Ok(None)` when they are the source captions.
    pub(crate) fn enum_captions_translated(&self, id: u32) -> Result<Option<Vec<(i32, String)>>, String> {
        let Some(why) = self.enum_caption_refusal(id, None) else {
            return Ok(None);
        };
        let o = &self.engine.program.objects[id as usize];
        let no_files = self
            .engine
            .program
            .apps
            .get(o.app as usize)
            .is_none_or(|a| a.translation_heads().is_empty());
        if o.kind == al_ir::ObjKind::Enum && self.only_foreign_translating_extensions_enum(id as usize) {
            return Ok(None);
        }
        if o.kind != al_ir::ObjKind::Enum || no_files {
            return Err(why);
        }
        let mut changed = false;
        let mut out = Vec::with_capacity(o.enum_captions.len());
        for (v, c) in &o.enum_captions {
            match self.enum_caption_translated(id, *v)? {
                Some(t) => {
                    changed = true;
                    out.push((*v, t));
                }
                None => out.push((*v, c.clone())),
            }
        }
        Ok(changed.then_some(out))
    }

    /// The caption of field `pos` of table `t` in the language in force, when a translation file can give it: `Ok(None)` for
    /// the source caption. A field an extension declares is looked up in its extension's file. A field the table itself
    /// declares (no `CaptionClass`, caption not changed by an extension) is looked up: one with `Caption` for every reader,
    /// one without Caption or with `CaptionML` only for `caption_read`; the others keep the step 1 refusal.
    /// `caption_read`: the read is `FieldCaption` or `FieldRef.Caption`, the readers corpus PR 1862 measures for a field without
    /// Caption and for a CaptionML field (`implicit_field_caption_translation`, `caption_ml_without_unit`); every other reader
    /// keeps main's answer for them.
    pub(crate) fn field_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        caption_read: bool,
    ) -> Result<Option<String>, String> {
        self.field_caption_translation_of(t, pos, caption_read, !class_field::UNDER_CLASS)
    }

    /// `under_class`: the Caption is read as the fallback of the field's CaptionClass.
    fn field_caption_translation_of(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        caption_read: bool,
        under_class: bool,
    ) -> Result<Option<String>, String> {
        let Some(why) = self.field_caption_translated(t, pos) else {
            return Ok(caption_read
                .then(|| self.implicit_field_caption_translation(t, pos, under_class))
                .flatten());
        };
        let object = t.object as usize;
        let Some(o) = self.engine.program.objects.get(object) else {
            return Err(why);
        };
        if let Some(ext) = self.declaring_extension(t, pos) {
            return self.extension_field_caption_translation(t, pos, ext, why, under_class);
        }
        if o.kind == al_ir::ObjKind::Table && self.only_foreign_translating_extensions(object) {
            return Ok(None);
        }
        // An extension that does not `modify` the caption leaves the table's unit in force
        // (corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_Dutch, corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_English: "LT R7144 Row"."No." is read as `Rijnummer`
        // while an extension of the same app adds a field). One `modify` of another app gives its own unit (below); any other
        // `modify` of the caption is not pinned.
        let modifies = o
            .table
            .as_ref()
            .and_then(|tb| tb.fields.get(pos))
            .map(|f| &f.caption_modifies);
        if o.kind != al_ir::ObjKind::Table || (!under_class && self.field_property(t, pos, "CaptionClass").is_some()) {
            return Err(why);
        }
        let what = || format!("the caption of field {} of table {}", t.fields[pos].name, t.name);
        // One `modify` of another app gives the unit of that app's file; a missing unit is not measured.
        match modifies.map(Vec::as_slice) {
            None | Some([]) => {}
            Some([(e, written)]) if self.engine.program.objects[*e].app != o.app && *written == t.fields[pos].name => {
                let ext = &self.engine.program.objects[*e];
                let xliff = format!(
                    "{} - {} - {}",
                    al_ir::xliff_part("TableExtension", &ext.name),
                    al_ir::xliff_part("Change", written),
                    al_ir::xliff_part("Property", "Caption")
                );
                let Some(text) = self.german_sibling_unit_text(ext.app as usize, &xliff, &what)? else {
                    return Err(why);
                };
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassFieldLanguage);
                return Ok(Some(text));
            }
            Some(_) => return Err(why),
        }
        if let Some(ml) = self.field_property(t, pos, "CaptionML") {
            return match caption_read {
                true => self.caption_ml_without_unit(t, pos, &ml).ok_or(why).map(Some),
                false => Err(why),
            };
        }
        self.german_sibling_unit_text(o.app as usize, &field_caption_unit(o, t, pos), &what)
    }

    /// Whether the file of the language in force of the app of table `t`, or of an app that extends it, may give a unit for the
    /// caption or the OptionCaption of field `pos` or for the caption of the table, declared or not. A file that cannot be read
    /// counts. Under 1033 no file is asked.
    pub(crate) fn has_name_translation(&self, t: &al_data::TableDef, pos: usize) -> bool {
        let p = &self.engine.program;
        let Some(o) = p.objects.get(t.object as usize) else {
            return false;
        };
        let units = [
            field_unit(o, t, pos, "Caption"),
            field_unit(o, t, pos, "OptionCaption"),
            format!(
                "{} - {}",
                al_ir::xliff_part("Table", &o.name),
                al_ir::xliff_part("Property", "Caption")
            ),
        ];
        std::iter::once(o)
            .chain(extensions_of(p, o))
            .any(|x| units.iter().any(|u| self.has_unit(x.app as usize, u)))
    }

    /// Whether the file of the language in force of enum `id`'s app may give a unit for the caption of its value `name`, with or
    /// without a declared `Caption`.
    pub(crate) fn has_enum_value_translation(&self, id: u32, name: &str) -> bool {
        let o = &self.engine.program.objects[id as usize];
        self.has_unit(o.app as usize, &enum_value_unit("Enum", &o.name, name))
    }

    /// Whether a translation file of app `app` for the language in force, of its culture or of another culture of the language,
    /// holds `unit`, or cannot be asked. [`Self::app_translation`] prefers the culture's own file and answers "no unit" when
    /// only another culture's file has it; which text BC prints in an error there is not measured.
    fn has_unit(&self, app: usize, unit: &str) -> bool {
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(a) = self.engine.program.apps.get(app) else {
            return false;
        };
        if language == 1033 || !translates_into(a, language) {
            return false;
        }
        let Some(culture) = crate::platform::culture_name(language) else {
            return true;
        };
        let heads = a.translation_heads();
        heads.is_empty()
            || heads.iter().enumerate().any(|(i, head)| {
                head.error.is_some()
                    || family(&head.target_language) == family(culture) && {
                        let file = a.translation_file(i);
                        file.error.is_some() || file.unit(unit).is_some()
                    }
            })
    }

    /// Whether the session language is [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`], the one language the field and enum caption paths
    /// below serve.
    fn under_probe_language(&self) -> bool {
        al_builtins::format::under_probe_language(al_builtins::format::FormatCtx::language(self))
    }

    /// The caption of field `pos` of `t`, a field of its table's own declaration with no Caption, CaptionML or CaptionClass,
    /// whose table no extension extends, under [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`]: the target of the unit `Table <table> -
    /// Field <field> - Property Caption` the app's file gives (assumption `xliff-implicit-field-caption`, corpus PR 1862
    /// TranslatedCaptionsDa.al FieldCaptions: `UdenTekst`, `Valgfelt`, `Opregning`). `None` keeps the field name, main's
    /// answer: no unit, a unit the lookup refuses, any other language and any other shape.
    /// Another language and a field with a CaptionClass that gave no text: assumption `caption-class-field-language`.
    fn implicit_field_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        under_class: bool,
    ) -> Option<String> {
        let object = t.object as usize;
        let o = self.engine.program.objects.get(object)?;
        let declares = |k: &str| self.field_property(t, pos, k).is_some();
        let class = declares("CaptionClass");
        let shape = o.kind == al_ir::ObjKind::Table
            && t.fields[pos].id < 2_000_000_000
            && !declares("Caption")
            && !declares("CaptionML")
            && (under_class || !class)
            && self.declaring_extension(t, pos).is_none()
            && !self.extended(object)
            && self.translated_read_refusal(object, String::new).is_some();
        if !shape {
            return None;
        }
        let culture = crate::platform::culture_name(al_builtins::format::FormatCtx::language(self));
        let fallbacks = match culture {
            Some("de-CH" | "de-AT") => GERMAN_FALLBACK,
            _ => PINNED_FALLBACKS,
        };
        let text = self
            .app_translation_from(o.app as usize, &field_caption_unit(o, t, pos), &String::new, fallbacks)
            .ok()??;
        al_builtins::assumptions::assume(match self.under_probe_language() && !class {
            true => al_builtins::assumptions::Assumption::XliffImplicitFieldCaption,
            false => al_builtins::assumptions::Assumption::CaptionClassFieldLanguage,
        });
        Some(text)
    }

    /// The caption of field `pos` of `t` with CaptionML `ml` under [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`] when its app's file
    /// has no unit for it: the DAN entry, else the ENU entry, else the field name (assumption `xliff-captionml-without-unit`,
    /// corpus PR 1862 TranslatedCaptionsDa.al CaptionMLBesideTranslationFile: `ML Felt`, `ML Enu Only`, `MLDeuOnly`). `None`
    /// keeps the refusal: a unit for the field (not measured), a unit the lookup refuses, a CaptionML that is not a list of
    /// literals, and any other language.
    fn caption_ml_without_unit(&self, t: &al_data::TableDef, pos: usize, ml: &str) -> Option<String> {
        let o = self.engine.program.objects.get(t.object as usize)?;
        if self.field_property(t, pos, "Caption").is_some() || self.extended(t.object as usize) {
            return None;
        }
        if self
            .app_translation(o.app as usize, &field_caption_unit(o, t, pos), &String::new)
            .ok()?
            .is_some()
        {
            return None;
        }
        let language = al_builtins::format::FormatCtx::language(self);
        let entry = al_builtins::format::caption_ml_text(ml, language).ok()?;
        let text = entry.unwrap_or_else(|| t.fields[pos].name.clone());
        let class = self.field_property(t, pos, "CaptionClass").is_some();
        al_builtins::assumptions::assume(match self.under_probe_language() && !class {
            true => al_builtins::assumptions::Assumption::XliffCaptionMlWithoutUnit,
            false => al_builtins::assumptions::Assumption::CaptionClassFieldLanguage,
        });
        Some(text)
    }

    /// The members (ordinal, name, caption) of Enum field `pos` of `t` for `FieldRef.OptionCaption`, `GetEnumValueCaption` and
    /// `GetEnumValueCaptionFromOrdinalValue` under [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`], when the app's file gives a unit
    /// target for the caption of every value of the enum (assumption `xliff-enum-fieldref-captions`, corpus PR 1862
    /// TranslatedCaptionsDa.al EnumFieldCaptions: `Lav,Høj`). `None` keeps main's refusal: any other language, a value without a
    /// caption or a unit, an enum with a CaptionML value, an extended enum, and every other reader.
    pub(crate) fn enum_field_captions_translated(
        &self,
        t: &al_data::TableDef,
        pos: usize,
    ) -> Option<Vec<(i32, String, String)>> {
        let RtType::Enum(id) = &t.fields[pos].ty else {
            return None;
        };
        let o = self.engine.program.objects.get(*id as usize)?;
        let shape = self.under_probe_language()
            && o.kind == al_ir::ObjKind::Enum
            && o.enum_captions_ml.is_empty()
            && o.enum_captions.len() == o.enum_values.len()
            && !self.extended(*id as usize)
            && self.enum_caption_refusal(*id, None).is_some();
        if !shape {
            return None;
        }
        let members = o
            .enum_values
            .iter()
            .map(|(ord, name)| match self.enum_caption_translated(*id, *ord) {
                Ok(Some(caption)) => Some((*ord, name.clone(), caption)),
                _ => None,
            })
            .collect::<Option<Vec<_>>>()?;
        self.note_enum(*id);
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffEnumFieldRefCaptions);
        Some(members)
    }

    /// Whether object `object` (a table, enum or page of an app that does not translate into the language in force, such as
    /// Base Application) is extended by apps that do translate into it, and none of those extensions can change what a
    /// caption read of it gives: BC then leaves the object's captions alone, `modify`d ones included. Pinned for the table
    /// Item and the enum Sales Document Type, extended by an app with an nl-NL file under 1043: fields the extension does not
    /// touch, fields it modifies with a `Caption` (with a unit of the extension's own id, of the original table's id, or of
    /// the wrong kind in the file, all ignored), and enum values (localization/app-xliff/lt-r7144-ext-caption/
    /// R7184BaseAppCaption.al:91-122, :145-165 and Sales Line in R7187PageCaption.al, al-runner issue 7184). For a page it
    /// decides the controls the extensions leave alone (`control_caption_translation`, which reads the extensions' own units
    /// for the captions they set): Base Application's Payment Methods and Territories, extended by an app with an nl-NL file
    /// under 1043 (corpus:"LPX Base Page Caption"/LPX_ExtendedPage_ControlCaptions_Dutch, corpus:"LPX Base Page Caption"/LPX_ActionOnlyExtensionAndPlainPage_ControlCaptions_Dutch, al-runner issue 7327). Not decided here
    /// (stays refused): an extension app whose files are not read (a package, a file that could not be read) or are of the
    /// same language for another culture.
    pub(crate) fn only_foreign_translating_extensions(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(base) = p.objects.get(object) else {
            return false;
        };
        let Some(culture) = crate::platform::culture_name(language) else {
            return false;
        };
        if base.id.is_none()
            || p.apps
                .get(base.app as usize)
                .is_none_or(|a| translates_into(a, language))
        {
            return false;
        }
        extensions_of(p, base).all(|o| {
            let Some(a) = p.apps.get(o.app as usize) else {
                return false;
            };
            !translates_into(a, language)
                || (!a.translation_heads().is_empty()
                    && a.translation_heads().iter().all(|f| {
                        f.error.is_none()
                            && (family(&f.target_language) != family(culture)
                                || f.target_language.eq_ignore_ascii_case(culture))
                    }))
        })
    }

    /// [`Self::only_foreign_translating_extensions`] for an enum. Values an enum extension adds read their source caption
    /// when no unit of the file names an enum extension (none does in corpus:"LT R7184 Base App Caption"); a file with such a unit keeps
    /// the refusal, since which unit BC reads for an extension's value is not pinned.
    fn only_foreign_translating_extensions_enum(&self, id: usize) -> bool {
        if !self.only_foreign_translating_extensions(id) {
            return false;
        }
        let p = &self.engine.program;
        let Some(base) = p.objects.get(id) else {
            return false;
        };
        !extensions_of(p, base)
            .filter_map(|o| p.apps.get(o.app as usize))
            .flat_map(read_files)
            .any(|f| f.units.iter().any(|(k, _)| k.starts_with("EnumExtension ")))
    }

    /// The table extension that declares field `pos` of `t`, when one does (`al_ir::Field::declared_in`).
    pub(crate) fn declaring_extension(&self, t: &al_data::TableDef, pos: usize) -> Option<usize> {
        let objects = &self.engine.program.objects;
        let declared = objects
            .get(t.object as usize)?
            .table
            .as_ref()?
            .fields
            .get(pos)?
            .declared_in? as usize;
        (declared != t.object as usize && objects.get(declared)?.kind == al_ir::ObjKind::TableExtension)
            .then_some(declared)
    }

    /// The caption of field `pos` of `t` that table extension `ext` declares, from the translation file of the extension's app:
    /// the unit `TableExtension <ext> - Field <field> - Property Caption`, as for a field of the app's own table
    /// (corpus:"LT R7144 Ext Field Caption", corpus PR 1156, al-runner issue 7144: a table extension of
    /// Base Application's Sales Invoice Header, read with FieldCaption and FieldRef.Caption under 1043; the source caption
    /// under 1031, which has no file, and 1033). An extension of a table of its own app reads the table's unit (below).
    /// Refused (`why`): a field with `CaptionML`, or `CaptionClass` outside its fallback read (`under_class`), and a table another extension in an app that translates
    /// into the language extends, when that extension is in the same app or a `modify` sets the field's caption (not pinned).
    fn extension_field_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        ext: usize,
        why: String,
        under_class: bool,
    ) -> Result<Option<String>, String> {
        let p = &self.engine.program;
        let e = &p.objects[ext];
        let language = al_builtins::format::FormatCtx::language(self);
        let other_translating_extension = p.objects.iter().enumerate().any(|(i, o)| {
            i != ext
                && o.kind == al_ir::ObjKind::TableExtension
                && o.extends_id == e.extends_id
                && p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language))
        });
        if self.field_property(t, pos, "CaptionML").is_some()
            || (!under_class && self.field_property(t, pos, "CaptionClass").is_some())
        {
            return Err(why);
        }
        // An extension of a table of its own app: a unit under the extension's own id is not read, the source caption
        // stays (corpus:"LT R7144 Ext Field Caption"/R7144_FieldCaption_Dutch, corpus:"LT R7144 Ext Field Caption"/R7144_FieldRefCaption_Dutch: 'Extension code' under 1043).
        if let Some(base) = p.objects.get(t.object as usize).filter(|b| b.app == e.app) {
            let table_unit = format!(
                "{} - {} - {}",
                al_ir::xliff_part("Table", &base.name),
                al_ir::xliff_part("Field", &t.fields[pos].name),
                al_ir::xliff_part("Property", "Caption")
            );
            let what = || format!("the caption of field {} of table {}", t.fields[pos].name, t.name);
            // The compiler writes the unit under the table's id (`Table <table> - Field <field>`), and BC shows it, also
            // beside another app's extension that leaves the field alone (assumption `caption-class-field-language`).
            let unmodified = (base.table.as_ref())
                .and_then(|tb| tb.fields.get(pos))
                .is_none_or(|f| f.caption_modifies.is_empty());
            return match self.german_sibling_unit_text(e.app as usize, &table_unit, &what)? {
                Some(text) if unmodified => {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassFieldLanguage);
                    Ok(Some(text))
                }
                None if !other_translating_extension => Ok(None),
                _ => Err(why),
            };
        }
        let xliff = format!(
            "{} - {} - {}",
            al_ir::xliff_part("TableExtension", &e.name),
            al_ir::xliff_part("Field", &t.fields[pos].name),
            al_ir::xliff_part("Property", "Caption")
        );
        let unit = self.german_sibling_unit_text(e.app as usize, &xliff, &|| {
            format!("the caption of field {} of table {}", t.fields[pos].name, t.name)
        })?;
        // Another extension of an app that translates into the language could `modify` the caption (not pinned for a
        // field an extension declares). With no unit for the field in the file the source caption is read either way
        // (corpus:"LT R7184 Base App Caption"/R7184_ItemFieldCaptions_English, corpus:"LT R7184 Base App Caption"/R7184_BaseAppEnumValue_Dutch and corpus:"LT R7187 Page Caption"/R7187_SalesLineCaptionClassField_Dutch,
        // al-runner issue 7184: extension fields of Item and Sales Line, no unit); with a unit it stays refused, but for the shape below.
        // A second extension of the table in ANOTHER app that does not `modify` the caption leaves the extension's unit in force
        // (corpus:"LT R7144 Ext Field Caption"/R7144_FieldCaption_Dutch, corpus:"LT R7144 Ext Field Caption"/R7144_FieldRefCaption_Dutch with the app "AL Language XApp C" published: its nl-NL file
        // and `XC XSM SalesInvHdr Ext` extend Sales Invoice Header without a `modify`; 'Betalings-ID' under 1043). A second
        // extension in the same app made them read 'Payment ID' (XRecMsTablesTests.al:41-45 header, which does not say which unit BC
        // uses), and a `modify` of the caption in another extension is not pinned: both stay refused.
        let same_app_other = p.objects.iter().enumerate().any(|(i, o)| {
            i != ext && o.kind == al_ir::ObjKind::TableExtension && o.extends_id == e.extends_id && o.app == e.app
        });
        let modified = p
            .objects
            .get(t.object as usize)
            .and_then(|b| b.table.as_ref())
            .and_then(|tb| tb.fields.get(pos))
            .is_some_and(|f| !f.caption_modifies.is_empty());
        if other_translating_extension && (same_app_other || modified) && unit.is_some() {
            return Err(why);
        }
        Ok(unit)
    }

    /// The caption of table `object` in the language in force, for a read step 1 refuses with `why`
    /// (`Session::caption_refused`): `Ok(None)` for the source caption. The unit `Table <table> - Property Caption` of the
    /// table's app gives it, with the assumption a caller that shows the unit's text must mark (corpus:"LT TA Xliff Tests"/TA_Captions_And_Options TableCaption and corpus:"LT TA Xliff Tests"/TA_Captions_And_Options RecordRef.Caption under 1043, the
    /// source under 1031 at corpus:"LT TA Xliff Tests"/TA_Captions_Language_Without_File). Refused: a table with `CaptionML`, an
    /// extension that decides its caption ([`Self::extension_decides_table_caption`] with `allow_own_app` or
    /// `allow_foreign_extension`, else any extension [`Self::extended`]), and a caption step 1 refuses for another reason
    /// (`al_ir::CAPTION_REFUSED`).
    /// `allow_own_app`: a table that only its own app's extensions extend, none declaring a Caption or CaptionML, still
    /// reads the owning app's unit. `allow_foreign_extension`: a table extended by one or more foreign extensions (one app
    /// or several, with or without extensions of the owning app), none declaring a caption and none holding a unit for it,
    /// reads the owning app's unit (`xliff-foreign-extension-base-unit`, measured for TableCaption and RecordRef.Caption
    /// only). A table whose own app ships no file of the language is refused as before.
    /// The readers a probe measured (`CaptionReader`) pass what it measured; every other reader (another error text, the
    /// `Get(RecordId)` error text) passes `false, false` and keeps the step 1 refusal.
    /// `Format(RecordId, 0, 1)` decides the shape itself (`record_id_caption`, T09/T10/T17/T18).
    pub(crate) fn table_caption_translation(
        &self,
        object: usize,
        why: String,
        allow_own_app: bool,
        allow_foreign_extension: bool,
    ) -> Result<Option<(String, Option<al_builtins::assumptions::Assumption>)>, String> {
        let Some(o) = self.engine.program.objects.get(object) else {
            return Err(why);
        };
        let caption = |k: &str| o.properties.iter().any(|(p, _)| p.eq_ignore_ascii_case(k));
        if o.kind != al_ir::ObjKind::Table
            || !caption("Caption")
            || caption("CaptionML")
            || o.properties
                .iter()
                .any(|(k, _)| k == al_ir::CAPTION_REFUSED || k == al_ir::EXT_CAPTION_OVER_OWN)
        {
            return Err(why);
        }
        // The owning app must ship the language's file and no extension may change the caption: its unit gives it, as for a
        // table no extension extends. Only the measured extension sets are served: extensions of the owning app only
        // (`xliff-own-app-extension-caption`), or one or more foreign extensions (from one app or several, with or without
        // own-app extensions) that declare no caption and hold no unit (`xliff-foreign-extension-base-unit`). The
        // assumption goes back only with a unit (a source caption is not the measured behavior).
        // `Format(RecordId, 0, 1)` keeps its own measured shapes (`record_id_caption`).
        let base_translates = self
            .engine
            .program
            .apps
            .get(o.app as usize)
            .is_some_and(|a| translates_into(a, al_builtins::format::FormatCtx::language(self)));
        let mut extension_assumption = None;
        if self.extended(object) {
            if !base_translates || (!allow_own_app && !allow_foreign_extension) {
                return Err(why);
            }
            if self.extension_decides_table_caption(object) {
                return Err(why);
            }
            extension_assumption = Some(match self.extension_set(object) {
                ExtensionSet::OwnAppOnly if allow_own_app => {
                    al_builtins::assumptions::Assumption::XliffOwnAppExtensionCaption
                }
                ExtensionSet::ForeignOrMixed if allow_foreign_extension => {
                    al_builtins::assumptions::Assumption::XliffForeignExtensionBaseUnit
                }
                _ => return Err(why),
            });
        }
        let xliff = format!(
            "{} - {}",
            al_ir::xliff_part("Table", &o.name),
            al_ir::xliff_part("Property", "Caption")
        );
        let unit = self.app_translation(o.app as usize, &xliff, &|| format!("the caption of table {}", o.name));
        unit.map(|u| u.map(|text| (text, extension_assumption)))
    }

    /// Whether an extension of table `object` decides its caption against the owning app's own unit: it declares a
    /// `Caption` or `CaptionML`, or an extension of another app ships a translation file of the language in force that holds
    /// this table's caption unit or could not be read (a package whose files are not read included) — which unit BC applies
    /// there is not pinned. An extension of the owning app that declares no caption sets none, and the owning app's unit
    /// gives it (BC 27.5, GlobalLanguage 1031: table "No. Series" in Business Foundation, extended by that app's own
    /// tableextension 308, reads `Nummernserie` from the app's de-DE unit); one or more foreign extensions that declare no
    /// caption and whose files hold no such unit leave the owning app's unit too (`xliff-foreign-extension-base-unit`).
    /// A table no extension extends: `false`.
    fn extension_decides_table_caption(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(o) = p.objects.get(object) else {
            return false;
        };
        let Some(culture) = crate::platform::culture_name(language) else {
            return false;
        };
        let xliff = format!(
            "{} - {}",
            al_ir::xliff_part("Table", &o.name),
            al_ir::xliff_part("Property", "Caption")
        );
        o.id.is_some()
            && extensions_of(p, o).any(|e| {
                if extension_declares_caption(e) {
                    return true;
                }
                if e.app == o.app {
                    return false;
                }
                let Some(a) = p.apps.get(e.app as usize) else {
                    return false;
                };
                if !translates_into(a, language) {
                    return false;
                }
                let heads = a.translation_heads();
                if heads.is_empty() {
                    // A package whose files are not read: whether it holds the caption's unit is not known.
                    return true;
                }
                // Only a file of the language can supply the caption. It is read (parsed once per run) only for such a head:
                // a file without this table's caption unit cannot change it, whatever its culture.
                (0..heads.len()).any(|i| {
                    let h = &heads[i];
                    if h.error.is_some() {
                        return h.target_language.is_empty() || family(&h.target_language) == family(culture);
                    }
                    family(&h.target_language) == family(culture) && a.translation_file(i).unit(&xliff).is_some()
                })
            })
    }

    /// The OptionCaption of field `pos` of `t` in the language in force, for a read step 1 refuses with `why`: `Ok(None)` for
    /// the source captions. The unit `Table <table> - Field <field> - Property OptionCaption` of the table's app gives the list
    /// (corpus:"LT TA Xliff Tests"/TA_Captions_And_Options FieldRef.OptionCaption `Eerste,Tweede,Derde` under 1043; corpus:"LT TA Xliff Tests"/TA_Captions_Language_Without_File the source under
    /// 1031). Refused when a unit exists: a field with OptionCaptionML, a field a table extension declares (unit `TableExtension
    /// <ext> - Field <field> - Property OptionCaption` of the extension's app), and a field of a table an extension extends.
    pub(crate) fn option_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        why: String,
    ) -> Result<Option<String>, String> {
        let object = t.object as usize;
        let Some(o) = self.engine.program.objects.get(object) else {
            return Err(why);
        };
        if o.kind != al_ir::ObjKind::Table {
            return Err(why);
        }
        // The unit is looked up first: a field without one keeps its own text (a value without a unit keeps its source,
        // corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate), whether it is Locked, has OptionCaptionML, or its table is extended.
        let declaring = self.declaring_extension(t, pos);
        let (app, kind, owner) = match declaring.and_then(|e| self.engine.program.objects.get(e)) {
            Some(e) => (e.app, "TableExtension", &e.name),
            None => (o.app, "Table", &o.name),
        };
        let xliff = format!(
            "{} - {} - {}",
            al_ir::xliff_part(kind, owner),
            al_ir::xliff_part("Field", &t.fields[pos].name),
            al_ir::xliff_part("Property", "OptionCaption")
        );
        let unit = self.app_translation(app as usize, &xliff, &|| {
            format!("the OptionCaption of field {} of table {}", t.fields[pos].name, t.name)
        })?;
        // With a unit, not pinned: a field a table extension declares, a field of a table an extension extends, and a field
        // with OptionCaptionML (which keeps its own text of the language without a unit, format-evaluate/
        // corpus:"LT EL Evaluate Language" EL_Option_NLB_2067, EL_Option_NLD_1043).
        if unit.is_some()
            && (declaring.is_some()
                || self.extended(object)
                || self.field_property(t, pos, "OptionCaptionML").is_some())
        {
            return Err(why);
        }
        Ok(unit)
    }

    /// [`Self::option_caption_translation`] of field number `field` of table number `table`, for Format and Evaluate: `None`
    /// keeps the source captions (1033, an app without a file of the language).
    pub(crate) fn translated_option_caption(&self, table: i32, field: i32) -> Result<Option<String>, Signal> {
        let t = u32::try_from(table).ok().and_then(|n| self.table_def(n));
        let Some(t) = t else {
            return Err(Signal::unsupported(format!(
                "the OptionCaption of a field of table {table}: the table is not known"
            )));
        };
        let Some(pos) = t.fields.iter().position(|f| i64::from(f.id) == i64::from(field)) else {
            return Err(Signal::unsupported(format!(
                "the OptionCaption of field {field} of table {}: no such field",
                t.name
            )));
        };
        let Some(why) = self.translated_read_refusal(t.object as usize, || {
            format!("the OptionCaption of field {} of table {}", t.fields[pos].name, t.name)
        }) else {
            return Ok(None);
        };
        self.option_caption_translation(&t, pos, why)
            .map_err(Signal::unsupported)
    }

    /// `Ctx::source_option_captions_in_force`: the language in force is 1033, the language corpus PR 1861 measured
    /// (format-evaluate/OptionEnumTextConversion.al:147-205), and the app of table number `table` ships no translation file of
    /// 1033 (`app_translates_into`).
    pub(crate) fn source_option_captions_in_force(&self, table: i32) -> bool {
        let Some(t) = u32::try_from(table).ok().and_then(|n| self.table_def(n)) else {
            return false;
        };
        al_builtins::format::FormatCtx::language(self) == 1033 && !self.app_translates_into(t.object as usize, 1033)
    }

    /// A Label of app `app` whose XLIFF unit is `xliff`, in the language in force (`System.TranslatedText#1` with an id).
    pub(crate) fn translated_app_text(&self, app: &str, what: &str, xliff: &str) -> Result<Option<String>, Signal> {
        let Some(index) = self
            .engine
            .program
            .apps
            .iter()
            .position(|a| a.id.eq_ignore_ascii_case(app))
        else {
            return Ok(None);
        };
        self.german_sibling_unit_text(index, xliff, &|| what.to_string())
            .map_err(Signal::unsupported)
    }
}

/// Whether extension object `e` declares a `Caption` or `CaptionML` (`record_id_caption_shape` and
/// `extension_decides_table_caption`).
fn extension_declares_caption(e: &al_ir::Object) -> bool {
    e.properties
        .iter()
        .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
}

/// The text unit `unit` gives (`None`: no unit, the source text stays). A unit without a state gives its target
/// (corpus:"LT TA Xliff Tests"/TA_Label_Text); one with any `state` gives it too, as ADR-053 decision 1 says, flagged until the corpus probe
/// TlTranslationCells.al TL_UnitForms_Dutch pins the states (assumption `xliff-unit-state`).
fn unit_text(unit: Option<(&str, &al_ir::UnitState)>) -> Result<Option<String>, String> {
    use al_builtins::assumptions::{Assumption, assume};
    Ok(unit.map(|(text, state)| {
        if *state != al_ir::UnitState::Absent {
            assume(Assumption::XliffUnitState);
        }
        text.to_string()
    }))
}

/// The XLIFF id of the caption of value `value` that object `owner` of kind `kind` (`Enum`, `EnumExtension`) declares.
fn enum_value_unit(kind: &str, owner: &str, value: &str) -> String {
    format!(
        "{} - {} - {}",
        al_ir::xliff_part(kind, owner),
        al_ir::xliff_part("EnumValue", value),
        al_ir::xliff_part("Property", "Caption")
    )
}

/// The XLIFF unit id of the caption of field `pos` of table `o` (`Table <table> - Field <field> - Property Caption`).
fn field_caption_unit(o: &al_ir::Object, t: &al_data::TableDef, pos: usize) -> String {
    field_unit(o, t, pos, "Caption")
}

/// The XLIFF unit id of the property `property` of field `pos` of table `o`.
fn field_unit(o: &al_ir::Object, t: &al_data::TableDef, pos: usize, property: &str) -> String {
    format!(
        "{} - {} - {}",
        al_ir::xliff_part("Table", &o.name),
        al_ir::xliff_part("Field", &t.fields[pos].name),
        al_ir::xliff_part("Property", property)
    )
}

fn refusal(what: &str, language: i32) -> String {
    format!("translations are not supported: {what} under GlobalLanguage {language} (the app ships a translation file)")
}
